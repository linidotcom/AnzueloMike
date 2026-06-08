# Informe del laboratorio: Django con MySQL en Docker

Nombre: Diaz Reyes Luis Ignacio
Proyecto: anzuelomike (rama v01)
Fecha: 07/06/2026

## De qué se trató

La idea de este laboratorio era agarrar un proyecto Django que ya existía y levantarlo dentro de Docker, pero con la base de datos MySQL corriendo aparte en su propio contenedor,  no instalar nada de MySQL en mi máquina, sino que todo viva dentro de contenedores. Al final tenía que demostrar que las migraciones corrían bien y que podía entrar al admin de Django conectado a esa base.

## Los comandos que fui usando

Lo primero fue clonar el repo en la rama que pedían:

```bash
git clone -b v01 https://gitlab.com/mikecardona076/anzuelomike.git
cd anzuelomike
```

Después creé en la raíz del proyecto tres archivos que son los que hacen la magia de Docker: el docker-compose.yml, el Dockerfile y un .env donde puse las credenciales de la base. Y aparte edité el settings.py para que en vez de SQLite usara MySQL.

Algo que me costó un rato darme cuenta es que el settings.py no estaba en la carpeta anzuelo_main como uno pensaría, esa en realidad es una app. El settings.py estaba en geo_mike, lo confirmé abriendo el manage.py donde dice DJANGO_SETTINGS_MODULE = geo_mike.settings.

![Bloque DATABASES en settings.py](screens/paso1.png)

Con todo listo levanté los contenedores:

```bash
docker compose up -d --build
```

![Levantando los contenedores](screens/paso2.png)

Y revisé que los dos estuvieran arriba:

```bash
docker compose ps
```

![Contenedores corriendo](screens/paso3.png)

Como la app anzuelo_main tiene sus propios modelos primero generé las migraciones:

```bash
docker compose exec web python manage.py makemigrations anzuelo_main
```

![Generando migraciones](screens/paso4.png)

Y luego ya las apliqué a la base:

```bash
docker compose exec web python manage.py migrate
```

![Migraciones aplicadas](screens/paso5.png)

Cree el superusuario para poder entrar al admin:

```bash
docker compose exec web python manage.py createsuperuser
```

![Creando superusuario](screens/paso6.png)

Para asegurarme de que las tablas de verdad quedaron dentro de MySQL me metí al contenedor de la base y las listé:

```bash
docker compose exec db mysql -u anzuelo_user -panzuelo_pass anzuelo_db -e "SHOW TABLES;"
```

![Tablas dentro de MySQL](screens/paso7.png)

Y por último entré al admin en http://localhost:8000/admin con el usuario que había creado, y ahí ya se ve que Django está hablando con MySQL sin problema.

![Admin de Django funcionando](screens/paso8.png)

## El bloque que cambié en settings.py

Esto es lo único que toqué de la configuración de Django, agregué el import os arriba y cambié el bloque de la base:

```python
import os

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.mysql',
        'NAME': os.getenv('DB_NAME', 'anzuelo_db'),
        'USER': os.getenv('DB_USER', 'anzuelo_user'),
        'PASSWORD': os.getenv('DB_PASSWORD', 'anzuelo_pass'),
        'HOST': os.getenv('DB_HOST', 'localhost'),
        'PORT': os.getenv('DB_PORT', '3306'),
        'OPTIONS': {
            'init_command': "SET sql_mode='STRICT_TRANS_TABLES'",
            'charset': 'utf8mb4',
        },
    }
}
```

Lo importante acá es que por defecto el HOST dice localhost, pero dentro de Docker eso no sirve porque el contenedor de Django no encuentra a MySQL en localhost. Por eso en el .env puse DB_HOST=db, que es el nombre que le di al servicio de MySQL en el compose. Django lee esa variable con os.getenv y ahí sí se conecta.

## Errores que me salieron y cómo los arreglé

El primero fue que el archivo de dependencias del repo está mal escrito a propósito, se llama requierements.txt en vez de requirements.txt. Cuando intenté instalar con el nombre normal me decía que no encontraba el archivo. Lo resolví poniendo el nombre tal cual está, con el typo, dentro del Dockerfile.

También me apareció  2002 Can't connect to MySQL server on localhost. Ese fue justo el tema del HOST que conté arriba, lo solucioné dejando DB_HOST=db en el .env.

Y la última cosa rara fue que a veces el contenedor de Django se caía apenas arrancaba porque MySQL todavía no terminaba de prender. Para eso le puse un healthcheck al servicio de la base y en el de Django un depends_on con condition service_healthy, así Django espera a que MySQL esté listo antes de encender.

## Explicación rápida del flujo

Básicamente el git clone solo trae el código pero no la base ni las librerías. El Dockerfile dice cómo armar la imagen de Django con todo lo que necesita. El docker-compose junta los dos contenedores, el de Django y el de MySQL, y los conecta en una red  donde se encuentran por el nombre del servicio. El docker compose up prende todo, el migrate crea las tablas en MySQL y el admin termina de confirmar que la conexión funciona de punta a punta.

## Preguntas de reflexión

**Ventajas de tener Django y MySQL en contenedores separados en vez de todo instalado en local**

La principal para mí es que no ensucio mi computadora, no tengo que andar instalando MySQL en mi pc  con el riesgo de que choque con otra versión o que quede corriendo de fondo, si no necesito del proyecto borro los contenedores y listo, no queda nada.

Aparte cualquier compañero puede levantar exactamente el mismo entorno con un solo comando.

**Si tuviera que llevarlo a producción qué cambiaría**

No dejaría el puerto 3306 de MySQL expuesto  y manejaría las contraseñas con algo más seguro que un .env, como los secrets de Docker.

**Por qué se necesita mysqlclient y no basta con mysql-connector-python**

Porque el motor que usa este proyecto, django.db.backends.mysql, está hecho para trabajar con mysqlclient, que es el módulo MySQLdb. mysqlclient está escrito en C sobre la librería nativa de MySQL así que es más rápido, y además es el que la documentación oficial de Django recomienda.

mysql-connector-python es de Oracle y está hecho en Python puro, es más lento y no funciona con ese motor de Django. Para poder usarlo habría que cambiar el ENGINE a otro distinto y aun así da problemas de compatibilidad con el ORM. Por eso para este laboratorio lo correcto era instalar mysqlclient.

## Conclusión

Este ejercicio me sirvió para entender cómo un equipo de verdad levanta un proyecto sin tener que instalar cada cosa a mano, lo más importante no fue programar en Django sino conectar bien las piezas, sobre todo entender que dentro de Docker los servicios se buscan por nombre y no por localhost, instalar el driver correcto con sus librerías, y hacer que Django espere a que la base esté lista antes de arrancar.

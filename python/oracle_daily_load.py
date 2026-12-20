import oracledb
from getpass import getpass
from datetime import datetime

password = getpass("Enter Oracle password: ")

load_date = datetime.strptime(
    input("Enter load date (YYYY-MM-DD): "),
    "%Y-%m-%d"
)

try:
    with oracledb.connect(
        user="RETAILMART",
        password=password,
        dsn="localhost:1521/XEPDB1"
    ) as connection:

        print("Oracle connected successfully!")

        with connection.cursor() as cursor:

            cursor.callproc(
                "PKG_RETAILMART.LOAD_DAILY_SALES",
                [load_date]
            )

            connection.commit()

            print("Daily load completed successfully!")
            print("Load Date:", load_date.date())

except Exception as e:
    print("Daily load failed!")
    print("Error:", e)
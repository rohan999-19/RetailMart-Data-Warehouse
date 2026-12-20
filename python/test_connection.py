import oracledb
from getpass import getpass

password = getpass("Enter Oracle password: ")

with oracledb.connect(
    user="RETAILMART",
    password=password,
    dsn="localhost:1521/XEPDB1"
) as connection:

    print("Oracle connected successfully!")

    with connection.cursor() as cursor:

        cursor.execute(
            "SELECT COUNT(*) FROM FACT_SALES"
        )

        result = cursor.fetchone()

        print("Total Sales Records:", result[0])
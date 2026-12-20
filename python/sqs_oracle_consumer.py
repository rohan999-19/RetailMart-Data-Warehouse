import boto3
import oracledb
import json
import re
from datetime import datetime
from getpass import getpass

QUEUE_URL = (
    "https://sqs.us-east-1.amazonaws.com/"
    "463771485703/RetailMart-Oracle-Load-Queue"
)

sqs = boto3.client("sqs", region_name="us-east-1")

password = getpass("Enter Oracle password: ")

with oracledb.connect(
    user="RETAILMART",
    password=password,
    dsn="localhost:1521/XEPDB1"
) as connection:

    print("Oracle connected successfully!")
    print("Waiting for SQS messages...")

    response = sqs.receive_message(
        QueueUrl=QUEUE_URL,
        MaxNumberOfMessages=1,
        WaitTimeSeconds=20,
        VisibilityTimeout=300
    )

    messages = response.get("Messages", [])

    if not messages:
        print("No messages available.")

    for message in messages:

        try:
            body = json.loads(message["Body"])

            print("SQS message received!")

            if body.get("statusCode") != 200 or not body.get("files"):
                raise ValueError("Invalid load request")

            for file in body["files"]:

                file_name = file["file_name"]

                print("File Name:", file_name)
                print("Total Records:", file["total_records"])

                match = re.search(
                    r"sales_(\d{8})\.csv$",
                    file_name
                )

                if not match:
                    raise ValueError("Invalid file name")

                load_date = datetime.strptime(
                    match.group(1),
                    "%Y%m%d"
                )

                print("Load Date:", load_date.date())

                with connection.cursor() as cursor:

                    cursor.callproc(
                        "PKG_RETAILMART.LOAD_DAILY_SALES",
                        [load_date]
                    )

                print("Oracle procedure executed successfully!")

            connection.commit()

            sqs.delete_message(
                QueueUrl=QUEUE_URL,
                ReceiptHandle=message["ReceiptHandle"]
            )

            print("SQS message deleted successfully!")
            print("RetailMart pipeline completed!")

        except Exception as e:

            connection.rollback()

            print("Processing failed!")
            print("Error:", e)
            print("SQS message retained for retry.")
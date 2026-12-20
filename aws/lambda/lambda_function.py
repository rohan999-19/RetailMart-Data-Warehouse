import boto3
import csv
import io
from urllib.parse import unquote_plus

s3 = boto3.client('s3')

def lambda_handler(event, context):

    results = []

    for record in event['Records']:

        bucket = record['s3']['bucket']['name']

        key = unquote_plus(
            record['s3']['object']['key']
        )

        if not key.lower().endswith('.csv'):
            continue

        response = s3.get_object(
            Bucket=bucket,
            Key=key
        )

        content = response['Body'].read().decode('utf-8-sig')

        reader = csv.DictReader(io.StringIO(content))

        rows = list(reader)

        print("Bucket:", bucket)
        print("File Name:", key)
        print("Total Records:", len(rows))
        print("CSV Columns:", reader.fieldnames)

        results.append({
            "file_name": key,
            "total_records": len(rows)
        })

    return {
        "statusCode": 200,
        "message": "CSV processing completed",
        "files": results
    }
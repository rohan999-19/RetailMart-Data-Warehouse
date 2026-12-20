# RetailMart — From Raw CSV to a Sales Data Warehouse

## Project Overview

RetailMart is an end-to-end data engineering and data warehousing project that transforms raw retail sales CSV files into a structured, analytics-ready sales data warehouse using Oracle SQL, PL/SQL, Python, and AWS cloud services.

The project demonstrates data ingestion, data quality validation, ETL processing, dimensional modeling, historical data tracking, workflow orchestration, and event-driven automation.

## Project Objectives

- Ingest and process raw retail sales data.
- Identify invalid and duplicate records.
- Implement a star schema data warehouse.
- Maintain historical product information using Slowly Changing Dimension Type 2.
- Automate daily sales processing using Python and AWS.
- Maintain ETL audit and error logs.
- Enable business intelligence and sales analytics.

## Technology Stack

| Category | Technologies |
|---|---|
| Database | Oracle Database |
| Database Development | Oracle SQL Developer |
| Programming | Python, SQL, PL/SQL |
| Python Libraries | Boto3, oracledb |
| Cloud Storage | Amazon S3 |
| Serverless Computing | AWS Lambda |
| Event Management | Amazon EventBridge |
| Workflow Orchestration | AWS Step Functions |
| Messaging | Amazon SQS |
| Notifications | Amazon SNS |
| Security | AWS IAM |
| Version Control | Git and GitHub |

## System Architecture

The project follows an event-driven ETL architecture:

**CSV Files → Amazon S3 → EventBridge → Step Functions → Lambda → SQS → Python Consumer → Oracle Data Warehouse**

AWS SNS provides failure notifications for configured workflow errors.

Detailed architecture: [View Architecture Diagram](docs/architecture.md)

![RetailMart Architecture](docs/architecture.png)

## Data Warehouse Design

The warehouse follows a star schema architecture.

### Fact Table

- FACT_SALES

### Dimension Tables

- DIM_CUSTOMER
- DIM_PRODUCT
- DIM_STORE
- DIM_DATE

Surrogate keys are used to establish relationships between fact and dimension tables.

## Data Quality and Validation

The data validation layer handles:

- Missing values
- Invalid date formats
- Invalid numeric values
- Duplicate records
- Invalid quantities and prices
- Discount validation
- Separation of valid and rejected records

### Data Processing Tables

| Database Object | Purpose |
|---|---|
| RAW_SALES | Stores raw sales records |
| VW_SALES_VALIDATION | Performs data quality validation |
| STG_SALES | Stores validated staging records |
| REJECTED_SALES | Stores rejected records |
| FACT_SALES | Stores analytics-ready sales transactions |
| ETL_AUDIT_LOG | Tracks ETL execution |
| ETL_ERROR_LOG | Records ETL errors |

## Slowly Changing Dimension Type 2

SCD Type 2 is implemented to preserve historical product information, including changes in product prices and categories.

Instead of overwriting historical information, new dimension versions are maintained to support accurate historical sales analysis.

## PL/SQL ETL Implementation

The PKG_RETAILMART package encapsulates database-side ETL operations.

The LOAD_DAILY_SALES procedure processes sales data for a specified load date.

Key responsibilities include:

- Daily sales processing
- Data validation
- Dimension management
- Fact table loading
- Audit logging
- Exception handling

## AWS Automation Workflow

1. Retail sales CSV files are uploaded to Amazon S3.
2. Amazon EventBridge detects object creation events.
3. AWS Step Functions starts the processing workflow.
4. AWS Lambda reads the CSV file and extracts processing metadata.
5. Amazon SQS receives the Oracle load request.
6. The Python consumer retrieves the SQS message.
7. Python connects to Oracle using oracledb.
8. The PL/SQL procedure executes the daily ETL process.
9. The SQS message is deleted after successful processing.
10. Configured workflow failures are routed to Amazon SNS.

## Business Analytics

The warehouse supports analytical queries such as:

- Total sales revenue
- Product-wise sales
- Customer-wise sales
- Store-wise sales
- Monthly sales trends
- Category-wise sales performance
- Historical product price analysis

## Project Highlights

- End-to-end retail data engineering pipeline.
- Approximately 182,634 staging and fact records reported during project development.
- Star schema dimensional modeling.
- Historical data management using SCD Type 2.
- Modular PL/SQL ETL implementation.
- Event-driven AWS workflow orchestration.
- Asynchronous messaging using Amazon SQS.
- Python and Oracle database integration.
- ETL auditing and exception handling.

## Repository Structure

```text
RetailMart_Project/
├── aws/
│   ├── lambda/
│   └── step_functions/
├── docs/
│   ├── architecture.md
│   └── screenshots/
├── sql/
├── python/
├── requirements.txt
└── README.md
```

## Getting Started

### Prerequisites

- Oracle Database
- Oracle SQL Developer
- Python 3
- AWS account
- AWS CLI or configured AWS credentials
- Git

### Install Python Dependencies

```bash
pip install -r requirements.txt
```

### Database Setup

Execute the Oracle SQL and PL/SQL scripts in dependency order to create the required tables, views, dimensions, fact table, and ETL package.

### AWS Configuration

Configure the required S3 bucket, Lambda function, EventBridge rule, Step Functions state machine, SQS queue, SNS topic, and IAM permissions.

Replace environment-specific configuration values with your own AWS resources.

### Run the Python Consumer

```bash
python python/sqs_oracle_consumer.py
```

Provide the required Oracle connection details and credentials securely.

## Implementation Screenshots
### Amazon S3 - Raw Data Storage
![Amazon S3](docs/screenshots/aws-raw-csv.png)

### AWS Lambda
![AWS Lambda](docs/screenshots/aws-lambda.png)

### Amazon EventBridge
![EventBridge](docs/screenshots/aws-eventbridge.png)

### AWS Step Functions
![Step Functions](docs/screenshots/aws-step-functions.png)

### Python and Oracle Connectivity
![Python Oracle](docs/screenshots/connection-python.png)

### Oracle Data Warehouse
![Oracle Output 1](docs/screenshots/ss1.png)

![Oracle Output 2](docs/screenshots/ss2.png)

![Oracle Output 3](docs/screenshots/ss3.png)

![Oracle Output 4](docs/screenshots/ss4.png)


## Security

AWS credentials, Oracle passwords, and other sensitive configuration values must not be committed to the repository.

## Future Enhancements

- Advanced database performance tuning.
- Amazon Bedrock integration.
- Automated deployment using Infrastructure as Code.
- Business intelligence dashboards.
- Enhanced pipeline monitoring and alerting.
- Automated testing and CI/CD integration.

## Conclusion

RetailMart demonstrates how traditional relational data warehousing can be integrated with modern cloud-based event-driven architectures to build a scalable and maintainable retail sales processing solution.

## Author

**Rohan Jaiswal**

B.Tech — Computer Science and Engineering (Artificial Intelligence)

Interests: Data Engineering, Cloud Computing, SQL, Python and Data Analytics.
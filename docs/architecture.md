# RetailMart Architecture

```mermaid
flowchart TD
    A[Retail Sales CSV Files] --> B[Amazon S3]
    B --> C[Amazon EventBridge]
    C --> D[AWS Step Functions]
    D --> E[AWS Lambda]

    E -->|Success| F[Amazon SQS]
    E -->|Failure| G[Amazon SNS]

    F --> H[Python SQS Consumer]
    H --> I[Oracle PL/SQL Package]

    I --> J[RAW_SALES]
    J --> K[VW_SALES_VALIDATION]

    K --> L[STG_SALES]
    K --> M[REJECTED_SALES]

    L --> N[Dimension Tables]
    N --> O[SCD Type 2]
    L --> P[FACT_SALES]
    N --> P

    I --> Q[ETL_AUDIT_LOG]
    I --> R[ETL_ERROR_LOG]

    P --> S[Business Analytics]
```

create or replace PACKAGE BODY PKG_RETAILMART AS

    PROCEDURE LOAD_DAILY_SALES (
        P_LOAD_DATE IN DATE
    ) IS

        V_RUN_ID          NUMBER;
        V_ROWS_READ       NUMBER := 0;
        V_ROWS_LOADED     NUMBER := 0;
        V_ROWS_REJECTED   NUMBER := 0;
        V_ROWS_SKIPPED    NUMBER := 0;

        V_SOURCE_FILE     VARCHAR2(200);
        V_PROCESS_STEP    VARCHAR2(100);
        V_ERROR_CODE      NUMBER;
        V_ERROR_MESSAGE   VARCHAR2(4000);
        V_ERROR_BACKTRACE VARCHAR2(4000);

    BEGIN

        IF P_LOAD_DATE IS NULL THEN
            RAISE_APPLICATION_ERROR(
                -20001, 'Load date cannot be NULL'
            );
        END IF;

        V_SOURCE_FILE :=
            'sales_' ||
            TO_CHAR(P_LOAD_DATE, 'YYYYMMDD') ||
            '.csv';

        -- STEP 1: Start audit logging

        V_PROCESS_STEP := 'START AUDIT';

        INSERT INTO ETL_AUDIT_LOG (
            LOAD_DATE,
            START_TIME,
            STATUS
        )
        VALUES (
            TRUNC(P_LOAD_DATE),
            SYSTIMESTAMP,
            'RUNNING'
        )
        RETURNING RUN_ID INTO V_RUN_ID;

        COMMIT;

        -- STEP 2: Count source records

        V_PROCESS_STEP := 'COUNT RAW RECORDS';

        SELECT COUNT(*)
        INTO V_ROWS_READ
        FROM RAW_SALES
        WHERE LOWER(SOURCE_FILE) =
              LOWER(V_SOURCE_FILE);

        IF V_ROWS_READ = 0 THEN
            RAISE_APPLICATION_ERROR(
                -20002, 'No source records found'
            );
        END IF;

        -- STEP 3: Count rejected records

        V_PROCESS_STEP := 'COUNT REJECTED RECORDS';

        SELECT COUNT(*)
        INTO V_ROWS_REJECTED
        FROM VW_SALES_VALIDATION
        WHERE LOWER(SOURCE_FILE) =
              LOWER(V_SOURCE_FILE)
        AND REJECTION_REASON IS NOT NULL;

        -- STEP 4: Load rejected records

        V_PROCESS_STEP := 'LOAD REJECTED SALES';

        INSERT INTO REJECTED_SALES (
            RAW_ID,
            BILL_ID,
            BILL_DATE,
            STORE_ID,
            CUSTOMER_ID,
            PRODUCT_ID,
            QTY,
            UNIT_PRICE,
            DISCOUNT,
            SOURCE_FILE,
            REJECTION_REASON,
            REJECTED_AT
        )
        SELECT
            V.RAW_ID,
            V.BILL_ID,
            V.BILL_DATE,
            V.STORE_ID,
            V.CUSTOMER_ID,
            V.PRODUCT_ID,
            V.QTY,
            V.UNIT_PRICE,
            V.DISCOUNT,
            V.SOURCE_FILE,
            V.REJECTION_REASON,
            SYSTIMESTAMP
        FROM VW_SALES_VALIDATION V
        WHERE LOWER(V.SOURCE_FILE) =
              LOWER(V_SOURCE_FILE)
        AND V.REJECTION_REASON IS NOT NULL
        AND NOT EXISTS (
            SELECT 1
            FROM REJECTED_SALES R
            WHERE R.RAW_ID = V.RAW_ID
        );

        -- STEP 5: Load valid staging records

        V_PROCESS_STEP := 'LOAD STAGING SALES';

        INSERT INTO STG_SALES (
            RAW_ID,
            BILL_ID,
            BILL_DATE,
            STORE_ID,
            CUSTOMER_ID,
            PRODUCT_ID,
            QTY,
            UNIT_PRICE,
            DISCOUNT,
            NET_AMOUNT,
            SOURCE_FILE,
            LOAD_TIMESTAMP
        )
        SELECT
            V.RAW_ID,
            V.BILL_ID,
            V.CLEAN_DATE,
            V.STORE_ID,
            V.CUSTOMER_ID,
            V.PRODUCT_ID,
            V.CLEAN_QTY,
            V.CLEAN_PRICE,
            NVL(V.CLEAN_DISCOUNT, 0),
            ROUND(
                V.CLEAN_QTY * V.CLEAN_PRICE *
                (1 - NVL(V.CLEAN_DISCOUNT, 0)),
                2
            ),
            V.SOURCE_FILE,
            SYSTIMESTAMP
        FROM VW_SALES_VALIDATION V
        WHERE LOWER(V.SOURCE_FILE) =
              LOWER(V_SOURCE_FILE)
        AND V.REJECTION_REASON IS NULL
        AND NOT EXISTS (
            SELECT 1
            FROM STG_SALES S
            WHERE S.RAW_ID = V.RAW_ID
        );

        -- STEP 6: Count already loaded records

        V_PROCESS_STEP := 'COUNT EXISTING FACTS';

        SELECT COUNT(*)
        INTO V_ROWS_SKIPPED
        FROM VW_SALES_VALIDATION V
        WHERE LOWER(V.SOURCE_FILE) =
              LOWER(V_SOURCE_FILE)
        AND V.REJECTION_REASON IS NULL
        AND EXISTS (
            SELECT 1
            FROM FACT_SALES F
            WHERE F.RAW_ID = V.RAW_ID
        );

        -- STEP 7: Load fact table

        V_PROCESS_STEP := 'LOAD FACT SALES';

        INSERT INTO FACT_SALES (
            RAW_ID,
            BILL_ID,
            CUSTOMER_KEY,
            PRODUCT_KEY,
            STORE_KEY,
            DATE_KEY,
            QTY,
            UNIT_PRICE,
            DISCOUNT,
            NET_AMOUNT
        )
        SELECT
            S.RAW_ID,
            S.BILL_ID,
            C.CUSTOMER_KEY,
            P.PRODUCT_KEY,
            ST.STORE_KEY,
            D.DATE_KEY,
            S.QTY,
            S.UNIT_PRICE,
            NVL(S.DISCOUNT, 0),
            S.NET_AMOUNT

        FROM STG_SALES S

        JOIN DIM_CUSTOMER C
        ON S.CUSTOMER_ID = C.CUSTOMER_ID

        JOIN DIM_PRODUCT P
        ON S.PRODUCT_ID = P.PRODUCT_ID
        AND S.BILL_DATE >= P.EFFECTIVE_START_DATE
        AND (
            P.EFFECTIVE_END_DATE IS NULL
            OR S.BILL_DATE < P.EFFECTIVE_END_DATE
        )

        JOIN DIM_STORE ST
        ON S.STORE_ID = ST.STORE_ID

        JOIN DIM_DATE D
        ON TRUNC(S.BILL_DATE) = D.FULL_DATE

        WHERE LOWER(S.SOURCE_FILE) =
              LOWER(V_SOURCE_FILE)

        AND EXISTS (
            SELECT 1
            FROM VW_SALES_VALIDATION V
            WHERE V.RAW_ID = S.RAW_ID
            AND V.REJECTION_REASON IS NULL
        )

        AND NOT EXISTS (
            SELECT 1
            FROM FACT_SALES F
            WHERE F.RAW_ID = S.RAW_ID
        );

        V_ROWS_LOADED := SQL%ROWCOUNT;

        -- STEP 8: Reconcile record counts

        V_PROCESS_STEP := 'RECONCILIATION';

        IF V_ROWS_READ <>
           V_ROWS_LOADED +
           V_ROWS_REJECTED +
           V_ROWS_SKIPPED THEN

            RAISE_APPLICATION_ERROR(
                -20003,
                'Record reconciliation failed. Check dimension mappings.'
            );

        END IF;

        -- STEP 9: Update audit log

        V_PROCESS_STEP := 'UPDATE AUDIT';

        UPDATE ETL_AUDIT_LOG
        SET
            END_TIME = SYSTIMESTAMP,
            ROWS_READ = V_ROWS_READ,
            ROWS_LOADED = V_ROWS_LOADED,
            ROWS_REJECTED = V_ROWS_REJECTED,
            ROWS_SKIPPED = V_ROWS_SKIPPED,
            STATUS = CASE
                WHEN V_ROWS_REJECTED > 0
                THEN 'PARTIAL_SUCCESS'
                ELSE 'SUCCESS'
            END
        WHERE RUN_ID = V_RUN_ID;

        COMMIT;

        DBMS_OUTPUT.PUT_LINE(
            'Daily load completed successfully'
        );

        DBMS_OUTPUT.PUT_LINE(
            'Rows Read: ' || V_ROWS_READ
        );

        DBMS_OUTPUT.PUT_LINE(
            'Rows Loaded: ' || V_ROWS_LOADED
        );

        DBMS_OUTPUT.PUT_LINE(
            'Rows Rejected: ' || V_ROWS_REJECTED
        );

        DBMS_OUTPUT.PUT_LINE(
            'Rows Skipped: ' || V_ROWS_SKIPPED
        );

    EXCEPTION

        WHEN OTHERS THEN

            V_ERROR_CODE := SQLCODE;
            V_ERROR_MESSAGE := SQLERRM;
            V_ERROR_BACKTRACE :=
                DBMS_UTILITY.FORMAT_ERROR_BACKTRACE;

            ROLLBACK;

            IF V_RUN_ID IS NOT NULL THEN

                INSERT INTO ETL_ERROR_LOG (
                    RUN_ID,
                    LOAD_DATE,
                    PROCESS_STEP,
                    ERROR_CODE,
                    ERROR_MESSAGE,
                    ERROR_BACKTRACE
                )
                VALUES (
                    V_RUN_ID,
                    TRUNC(P_LOAD_DATE),
                    V_PROCESS_STEP,
                    V_ERROR_CODE,
                    V_ERROR_MESSAGE,
                    V_ERROR_BACKTRACE
                );

                UPDATE ETL_AUDIT_LOG
                SET
                    END_TIME = SYSTIMESTAMP,
                    ROWS_READ = V_ROWS_READ,
                    ROWS_LOADED = 0,
                    STATUS = 'FAILED',
                    ERROR_MESSAGE = V_ERROR_MESSAGE
                WHERE RUN_ID = V_RUN_ID;

                COMMIT;

            END IF;

            DBMS_OUTPUT.PUT_LINE(
                'Error: ' || V_ERROR_MESSAGE
            );

            RAISE;

    END LOAD_DAILY_SALES;

END PKG_RETAILMART;

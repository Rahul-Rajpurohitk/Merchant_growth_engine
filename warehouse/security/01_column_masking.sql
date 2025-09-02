-- =====================================================
-- COLUMN MASKING POLICIES FOR PII PROTECTION
-- =====================================================
-- Implements data masking for sensitive information to ensure privacy compliance
-- Supports GDPR, CCPA, and other privacy regulations

-- =====================================================
-- 1. EMAIL MASKING POLICY
-- =====================================================
-- Masks email addresses while preserving domain for analysis
-- Example: john.doe@company.com -> j***@company.com
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_email AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$') THEN 
      REGEXP_REPLACE(val, '(?<=.).*(?=@)', '***')
    ELSE '***@***'
  END;

-- =====================================================
-- 2. PHONE NUMBER MASKING POLICY
-- =====================================================
-- Masks phone numbers while preserving country code and last 4 digits
-- Example: +1-555-123-4567 -> +1-***-***-4567
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_phone AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^\\+?[0-9\\-\\s\\(\\)]+$') THEN
      REGEXP_REPLACE(val, '([0-9\\-\\s\\(\\)]{3,})([0-9]{4})$', '***-$2')
    ELSE '***-****'
  END;

-- =====================================================
-- 3. CREDIT CARD MASKING POLICY
-- =====================================================
-- Masks credit card numbers while preserving last 4 digits
-- Example: 1234-5678-9012-3456 -> ****-****-****-3456
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_credit_card AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^[0-9\\-\\s]{13,19}$') THEN
      REGEXP_REPLACE(val, '([0-9\\-\\s]{4,})([0-9]{4})$', '****-$2')
    ELSE '****-****'
  END;

-- =====================================================
-- 4. ADDRESS MASKING POLICY
-- =====================================================
-- Masks street addresses while preserving city and state
-- Example: 123 Main St, New York, NY -> *** Main St, New York, NY
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_address AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^[0-9]+\\s+.*') THEN
      REGEXP_REPLACE(val, '^([0-9]+)', '***')
    ELSE val
  END;

-- =====================================================
-- 5. NAME MASKING POLICY
-- =====================================================
-- Masks full names while preserving first letter
-- Example: John Doe -> J*** D***
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_name AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^[A-Za-z]+\\s+[A-Za-z]+$') THEN
      REGEXP_REPLACE(val, '([A-Za-z])([A-Za-z]+)', '$1***')
    WHEN REGEXP_LIKE(val, '^[A-Za-z]+$') THEN
      REGEXP_REPLACE(val, '([A-Za-z])([A-Za-z]+)', '$1***')
    ELSE '***'
  END;

-- =====================================================
-- 6. SSN MASKING POLICY
-- =====================================================
-- Masks Social Security Numbers
-- Example: 123-45-6789 -> ***-**-6789
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_ssn AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^[0-9]{3}-[0-9]{2}-[0-9]{4}$') THEN
      REGEXP_REPLACE(val, '^([0-9]{3})-([0-9]{2})', '***-**')
    WHEN REGEXP_LIKE(val, '^[0-9]{9}$') THEN
      REGEXP_REPLACE(val, '^([0-9]{5})', '***-**')
    ELSE '***-**-****'
  END;

-- =====================================================
-- 7. IP ADDRESS MASKING POLICY
-- =====================================================
-- Masks IP addresses while preserving network portion
-- Example: 192.168.1.100 -> 192.168.***.***
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_ip AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN REGEXP_LIKE(val, '^[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}$') THEN
      REGEXP_REPLACE(val, '([0-9]{1,3}\\.[0-9]{1,3})\\.([0-9]{1,3})\\.([0-9]{1,3})', '$1.***.***')
    ELSE '***.***.***.***'
  END;

-- =====================================================
-- 8. MERCHANT ID MASKING POLICY (FOR SENSITIVE ANALYSIS)
-- =====================================================
-- Masks merchant IDs for certain analysis scenarios
-- Example: M123456789 -> M***56789
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_merchant_id AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY', 'ROLE_ANALYST') THEN val
    WHEN val IS NULL THEN NULL
    WHEN LENGTH(val) > 5 THEN
      LEFT(val, 1) || '***' || RIGHT(val, 4)
    ELSE '***'
  END;

-- =====================================================
-- 9. USER ID MASKING POLICY
-- =====================================================
-- Masks user IDs for privacy protection
-- Example: U987654321 -> U***54321
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_user_id AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY') THEN val
    WHEN val IS NULL THEN NULL
    WHEN LENGTH(val) > 5 THEN
      LEFT(val, 1) || '***' || RIGHT(val, 4)
    ELSE '***'
  END;

-- =====================================================
-- 10. ORDER ID MASKING POLICY (FOR SENSITIVE ANALYSIS)
-- =====================================================
-- Masks order IDs for certain analysis scenarios
-- Example: O20250101123456789 -> O***56789
CREATE OR REPLACE MASKING POLICY merchant_growth.security.mask_order_id AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ROLE_ADMIN', 'ROLE_SECURITY', 'ROLE_ANALYST') THEN val
    WHEN val IS NULL THEN NULL
    WHEN LENGTH(val) > 8 THEN
      LEFT(val, 1) || '***' || RIGHT(val, 5)
    ELSE '***'
  END;

-- =====================================================
-- 11. APPLICATION EXAMPLES
-- =====================================================
-- Uncomment and modify these examples when you add PII columns to your tables

/*
-- Apply masking to users table (when created)
ALTER TABLE merchant_growth.core.users MODIFY COLUMN email SET MASKING POLICY merchant_growth.security.mask_email;
ALTER TABLE merchant_growth.core.users MODIFY COLUMN phone SET MASKING POLICY merchant_growth.security.mask_phone;
ALTER TABLE merchant_growth.core.users MODIFY COLUMN full_name SET MASKING POLICY merchant_growth.security.mask_name;
ALTER TABLE merchant_growth.core.users MODIFY COLUMN address SET MASKING POLICY merchant_growth.security.mask_address;
ALTER TABLE merchant_growth.core.users MODIFY COLUMN ssn SET MASKING POLICY merchant_growth.security.mask_ssn;

-- Apply masking to merchants table (for sensitive fields)
ALTER TABLE merchant_growth.core.merchants MODIFY COLUMN contact_email SET MASKING POLICY merchant_growth.security.mask_email;
ALTER TABLE merchant_growth.core.merchants MODIFY COLUMN contact_phone SET MASKING POLICY merchant_growth.security.mask_phone;
ALTER TABLE merchant_growth.core.merchants MODIFY COLUMN owner_name SET MASKING POLICY merchant_growth.security.mask_name;
ALTER TABLE merchant_growth.core.merchants MODIFY COLUMN business_address SET MASKING POLICY merchant_growth.security.mask_address;

-- Apply masking to orders table (for sensitive analysis)
ALTER TABLE merchant_growth.core.orders MODIFY COLUMN user_id SET MASKING POLICY merchant_growth.security.mask_user_id;
ALTER TABLE merchant_growth.core.orders MODIFY COLUMN order_id SET MASKING POLICY merchant_growth.security.mask_order_id;

-- Apply masking to payment information (when added)
ALTER TABLE merchant_growth.core.payments MODIFY COLUMN card_number SET MASKING POLICY merchant_growth.security.mask_credit_card;
ALTER TABLE merchant_growth.core.payments MODIFY COLUMN cardholder_name SET MASKING POLICY merchant_growth.security.mask_name;
*/

-- =====================================================
-- 12. VERIFICATION QUERIES
-- =====================================================
-- Uncomment to test masking policies after deployment
/*
-- Test email masking
SELECT 
  'john.doe@company.com' AS original_email,
  merchant_growth.security.mask_email('john.doe@company.com') AS masked_email;

-- Test phone masking
SELECT 
  '+1-555-123-4567' AS original_phone,
  merchant_growth.security.mask_phone('+1-555-123-4567') AS masked_phone;

-- Test name masking
SELECT 
  'John Doe' AS original_name,
  merchant_growth.security.mask_name('John Doe') AS masked_name;

-- Test credit card masking
SELECT 
  '1234-5678-9012-3456' AS original_card,
  merchant_growth.security.mask_credit_card('1234-5678-9012-3456') AS masked_card;
*/

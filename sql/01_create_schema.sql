CREATE DATABASE IF NOT EXISTS lending_risk
  CHARACTER SET utf8mb4;
USE lending_risk;

-- 1. राज्ये
CREATE TABLE geography (
  state_code CHAR(2) NOT NULL,
  CONSTRAINT pk_geography PRIMARY KEY (state_code)
);

-- 2. Loan status चा अर्थ
CREATE TABLE loan_status_dim (
  status_id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  loan_status  VARCHAR(60) NOT NULL,
  status_group ENUM('Good','Bad','Ongoing') NOT NULL,
  is_resolved  TINYINT(1) NOT NULL,
  is_default   TINYINT(1) NOT NULL DEFAULT 0,
  CONSTRAINT pk_loan_status PRIMARY KEY (status_id),
  CONSTRAINT uq_loan_status UNIQUE (loan_status),
  CONSTRAINT ck_status_flags CHECK (is_resolved IN (0,1) AND is_default IN (0,1))
);

INSERT INTO loan_status_dim (loan_status, status_group, is_resolved, is_default) VALUES
('Fully Paid', 'Good', 1, 0),
('Does not meet the credit policy. Status:Fully Paid', 'Good', 1, 0),
('Charged Off', 'Bad', 1, 1),
('Default', 'Bad', 1, 1),
('Does not meet the credit policy. Status:Charged Off', 'Bad', 1, 1),
('Current', 'Ongoing', 0, 0),
('In Grace Period', 'Ongoing', 0, 0),
('Late (16-30 days)', 'Ongoing', 0, 0),
('Late (31-120 days)', 'Ongoing', 0, 0);

-- 3. कर्जे
CREATE TABLE loans (
  loan_id          BIGINT UNSIGNED NOT NULL,
  loan_amnt        DECIMAL(10,2) NOT NULL,
  funded_amnt      DECIMAL(10,2) NOT NULL,
  term_months      TINYINT UNSIGNED NOT NULL,
  int_rate         DECIMAL(5,2) NOT NULL,
  installment      DECIMAL(10,2) NOT NULL,
  grade            CHAR(1) NOT NULL,
  sub_grade        CHAR(2) NOT NULL,
  purpose          VARCHAR(40) NOT NULL,
  application_type VARCHAR(20) NOT NULL,
  issue_date       DATE NOT NULL,
  status_id        TINYINT UNSIGNED NOT NULL,
  CONSTRAINT pk_loans PRIMARY KEY (loan_id),
  CONSTRAINT fk_loans_status FOREIGN KEY (status_id)
    REFERENCES loan_status_dim (status_id),
  CONSTRAINT ck_loan_amnt CHECK (loan_amnt > 0),
  CONSTRAINT ck_term CHECK (term_months IN (36, 60)),
  CONSTRAINT ck_int_rate CHECK (int_rate BETWEEN 0 AND 100),
  CONSTRAINT ck_grade CHECK (grade IN ('A','B','C','D','E','F','G'))
);

-- 4. अर्जदाराची माहिती (कर्ज घेताना)
CREATE TABLE borrower_profiles (
  loan_id             BIGINT UNSIGNED NOT NULL,
  emp_length_years    TINYINT UNSIGNED NULL,
  home_ownership      VARCHAR(10) NOT NULL,
  annual_inc          DECIMAL(14,2) NULL,
  verification_status VARCHAR(20) NOT NULL,
  state_code          CHAR(2) NOT NULL,
  dti                 DECIMAL(8,2) NULL,
  earliest_cr_line    DATE NULL,
  fico_range_low      SMALLINT UNSIGNED NULL,
  fico_range_high     SMALLINT UNSIGNED NULL,
  delinq_2yrs         SMALLINT UNSIGNED NULL,
  inq_last_6mths      SMALLINT UNSIGNED NULL,
  open_acc            SMALLINT UNSIGNED NULL,
  pub_rec             SMALLINT UNSIGNED NULL,
  revol_bal           DECIMAL(14,2) NULL,
  revol_util          DECIMAL(8,2) NULL,
  total_acc           SMALLINT UNSIGNED NULL,
  CONSTRAINT pk_borrower PRIMARY KEY (loan_id),
  CONSTRAINT fk_borrower_loan FOREIGN KEY (loan_id)
    REFERENCES loans (loan_id) ON DELETE CASCADE,
  CONSTRAINT fk_borrower_state FOREIGN KEY (state_code)
    REFERENCES geography (state_code),
  CONSTRAINT ck_fico CHECK (fico_range_high >= fico_range_low)
);

-- 5. परतफेड आणि निकाल (कर्ज दिल्यानंतरचा data)
CREATE TABLE repayments (
  loan_id         BIGINT UNSIGNED NOT NULL,
  total_pymnt     DECIMAL(14,2) NOT NULL DEFAULT 0,
  total_rec_prncp DECIMAL(14,2) NOT NULL DEFAULT 0,
  total_rec_int   DECIMAL(14,2) NOT NULL DEFAULT 0,
  recoveries      DECIMAL(14,2) NOT NULL DEFAULT 0,
  out_prncp       DECIMAL(14,2) NOT NULL DEFAULT 0,
  last_pymnt_date DATE NULL,
  CONSTRAINT pk_repayments PRIMARY KEY (loan_id),
  CONSTRAINT fk_repay_loan FOREIGN KEY (loan_id)
    REFERENCES loans (loan_id) ON DELETE CASCADE
);

-- Indexes: queries जलद करण्यासाठी
CREATE INDEX idx_loans_issue_date ON loans (issue_date);
CREATE INDEX idx_loans_grade ON loans (grade);
CREATE INDEX idx_loans_status ON loans (status_id);
CREATE INDEX idx_borrower_state ON borrower_profiles (state_code);
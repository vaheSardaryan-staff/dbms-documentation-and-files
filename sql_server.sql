CREATE DATABASE doq_db;

USE doq_db;

-- =============================================
-- DENTAL CLINIC DATABASE
-- SQL Server DDL Script
-- =============================================

-- =============================================
-- 1. USER MANAGEMENT
-- =============================================

CREATE TABLE users (
    id          INT           IDENTITY(1,1) PRIMARY KEY,
    full_name   NVARCHAR(150) NOT NULL,
    email       NVARCHAR(255) NOT NULL UNIQUE,
    role        NVARCHAR(50)  NOT NULL CHECK (role IN ('admin', 'dentist', 'assistant')),
    created_at  DATETIME2     NOT NULL DEFAULT GETDATE()
);

CREATE TABLE profiles (
    id                INT           IDENTITY(1,1) PRIMARY KEY,
    user_id           INT           NOT NULL UNIQUE,
    phone             NVARCHAR(30),
    avatar_url        NVARCHAR(500),
    subscription_plan NVARCHAR(50)  CHECK (subscription_plan IN ('basic', 'pro', 'enterprise')),
    CONSTRAINT FK_profiles_users FOREIGN KEY (user_id) REFERENCES users(id)
);

-- =============================================
-- 2. PATIENT MANAGEMENT
-- =============================================

CREATE TABLE patients (
    id             INT           IDENTITY(1,1) PRIMARY KEY,
    dentist_id     INT           NOT NULL,
    first_name     NVARCHAR(100) NOT NULL,
    last_name      NVARCHAR(100) NOT NULL,
    phone          NVARCHAR(30),
    email          NVARCHAR(255),
    date_of_birth  DATE,
    gender         NVARCHAR(10)  CHECK (gender IN ('male', 'female', 'other')),
    notes          NVARCHAR(MAX),
    created_at     DATETIME2     NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_patients_users FOREIGN KEY (dentist_id) REFERENCES users(id)
);

CREATE TABLE medical_history (
    id             INT           IDENTITY(1,1) PRIMARY KEY,
    patient_id     INT           NOT NULL,
    condition_type NVARCHAR(50)  NOT NULL CHECK (condition_type IN ('allergy', 'chronic_disease', 'medication', 'surgery')),
    description    NVARCHAR(MAX) NOT NULL,
    recorded_at    DATETIME2     NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_medical_history_patients FOREIGN KEY (patient_id) REFERENCES patients(id)
);

-- =============================================
-- 3. SERVICES / PROCEDURE CATALOG
-- =============================================

CREATE TABLE services (
    id               INT            IDENTITY(1,1) PRIMARY KEY,
    name             NVARCHAR(150)  NOT NULL,
    category         NVARCHAR(100)  CHECK (category IN ('restorative', 'preventive', 'orthodontic', 'surgical', 'cosmetic', 'diagnostic')),
    default_cost     DECIMAL(10, 2) NOT NULL,
    duration_minutes INT,
    description      NVARCHAR(MAX)
);

-- =============================================
-- 4. SCHEDULING
-- =============================================

CREATE TABLE appointments (
    id         INT           IDENTITY(1,1) PRIMARY KEY,
    dentist_id INT           NOT NULL,
    patient_id INT           NOT NULL,
    service_id INT,
    title      NVARCHAR(255),
    start_time DATETIME2     NOT NULL,
    end_time   DATETIME2     NOT NULL,
    status     NVARCHAR(20)  NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'completed', 'cancelled', 'no_show')),
    notes      NVARCHAR(MAX),
    CONSTRAINT FK_appointments_dentist  FOREIGN KEY (dentist_id) REFERENCES users(id),
    CONSTRAINT FK_appointments_patient  FOREIGN KEY (patient_id) REFERENCES patients(id),
    CONSTRAINT FK_appointments_service  FOREIGN KEY (service_id) REFERENCES services(id),
    CONSTRAINT CHK_appointments_times   CHECK (end_time > start_time)
);

-- =============================================
-- 5. CLINICAL RECORDS
-- =============================================

CREATE TABLE visits (
    id               INT           IDENTITY(1,1) PRIMARY KEY,
    patient_id       INT           NOT NULL,
    dentist_id       INT           NOT NULL,
    appointment_id   INT,
    visit_date       DATETIME2     NOT NULL,
    chief_complaint  NVARCHAR(MAX),
    diagnosis        NVARCHAR(MAX),
    status           NVARCHAR(20)  NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'completed')),
    CONSTRAINT FK_visits_patient      FOREIGN KEY (patient_id)     REFERENCES patients(id),
    CONSTRAINT FK_visits_dentist      FOREIGN KEY (dentist_id)     REFERENCES users(id),
    CONSTRAINT FK_visits_appointment  FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE treatments (
    id         INT            IDENTITY(1,1) PRIMARY KEY,
    visit_id   INT            NOT NULL,
    patient_id INT            NOT NULL,
    service_id INT            NOT NULL,
    cost       DECIMAL(10, 2) NOT NULL,
    status     NVARCHAR(20)   NOT NULL DEFAULT 'planned' CHECK (status IN ('planned', 'in_progress', 'completed')),
    notes      NVARCHAR(MAX),
    CONSTRAINT FK_treatments_visit    FOREIGN KEY (visit_id)   REFERENCES visits(id),
    CONSTRAINT FK_treatments_patient  FOREIGN KEY (patient_id) REFERENCES patients(id),
    CONSTRAINT FK_treatments_service  FOREIGN KEY (service_id) REFERENCES services(id)
);

CREATE TABLE treatment_teeth (
    id           INT          IDENTITY(1,1) PRIMARY KEY,
    treatment_id INT          NOT NULL,
    tooth_number INT          NOT NULL CHECK (tooth_number BETWEEN 1 AND 32),
    surface      NVARCHAR(20) CHECK (surface IN ('mesial', 'distal', 'occlusal', 'buccal', 'lingual')),
    CONSTRAINT FK_treatment_teeth_treatment FOREIGN KEY (treatment_id) REFERENCES treatments(id),
    CONSTRAINT UQ_treatment_tooth UNIQUE (treatment_id, tooth_number)
);

-- =============================================
-- 6. BILLING
-- =============================================

CREATE TABLE invoices (
    id           INT            IDENTITY(1,1) PRIMARY KEY,
    visit_id     INT            NOT NULL,
    patient_id   INT            NOT NULL,
    issued_date  DATETIME2      NOT NULL DEFAULT GETDATE(),
    due_date     DATETIME2,
    total_amount DECIMAL(10, 2) NOT NULL,
    discount     DECIMAL(10, 2) NOT NULL DEFAULT 0,
    status       NVARCHAR(20)   NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'issued', 'paid', 'overdue', 'cancelled')),
    CONSTRAINT FK_invoices_visit    FOREIGN KEY (visit_id)   REFERENCES visits(id),
    CONSTRAINT FK_invoices_patient  FOREIGN KEY (patient_id) REFERENCES patients(id),
    CONSTRAINT CHK_invoices_discount CHECK (discount >= 0 AND discount <= total_amount)
);

CREATE TABLE payments (
    id           INT            IDENTITY(1,1) PRIMARY KEY,
    invoice_id   INT            NOT NULL,
    patient_id   INT            NOT NULL,
    amount       DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    method       NVARCHAR(20)   NOT NULL CHECK (method IN ('cash', 'card', 'transfer', 'insurance')),
    payment_date DATETIME2      NOT NULL DEFAULT GETDATE(),
    notes        NVARCHAR(MAX),
    CONSTRAINT FK_payments_invoice  FOREIGN KEY (invoice_id) REFERENCES invoices(id),
    CONSTRAINT FK_payments_patient  FOREIGN KEY (patient_id) REFERENCES patients(id)
);

-- =============================================
-- INDEXES (for query performance)
-- =============================================

CREATE INDEX IX_patients_dentist       ON patients(dentist_id);
CREATE INDEX IX_appointments_patient   ON appointments(patient_id);
CREATE INDEX IX_appointments_dentist   ON appointments(dentist_id);
CREATE INDEX IX_appointments_start     ON appointments(start_time);
CREATE INDEX IX_visits_patient         ON visits(patient_id);
CREATE INDEX IX_visits_dentist         ON visits(dentist_id);
CREATE INDEX IX_treatments_visit       ON treatments(visit_id);
CREATE INDEX IX_treatment_teeth_treat  ON treatment_teeth(treatment_id);
CREATE INDEX IX_invoices_patient       ON invoices(patient_id);
CREATE INDEX IX_invoices_status        ON invoices(status);
CREATE INDEX IX_payments_invoice       ON payments(invoice_id);

-- =============================================
-- DENTAL CLINIC DATABASE
-- DML — Sample Data (40+ rows per table)
-- =============================================
USE doq_db;
GO

-- Delete in reverse FK order to avoid constraint violations
DELETE FROM payments;
DELETE FROM invoices;
DELETE FROM treatment_teeth;
DELETE FROM treatments;
DELETE FROM visits;
DELETE FROM appointments;
DELETE FROM medical_history;
DELETE FROM services;
DELETE FROM patients;
DELETE FROM profiles;
DELETE FROM users;

-- Reset identity counters back to 0
DBCC CHECKIDENT ('payments',       RESEED, 0);
DBCC CHECKIDENT ('invoices',       RESEED, 0);
DBCC CHECKIDENT ('treatment_teeth',RESEED, 0);
DBCC CHECKIDENT ('treatments',     RESEED, 0);
DBCC CHECKIDENT ('visits',         RESEED, 0);
DBCC CHECKIDENT ('appointments',   RESEED, 0);
DBCC CHECKIDENT ('medical_history',RESEED, 0);
DBCC CHECKIDENT ('services',       RESEED, 0);
DBCC CHECKIDENT ('patients',       RESEED, 0);
DBCC CHECKIDENT ('profiles',       RESEED, 0);
DBCC CHECKIDENT ('users',          RESEED, 0);

-- =============================================
-- 1. USERS (45 rows)
-- =============================================

INSERT INTO users (full_name, email, role) VALUES
('Dr. Armen Petrosyan',     'armen.petrosyan@dental.am',    'dentist'),
('Dr. Ani Hakobyan',        'ani.hakobyan@dental.am',       'dentist'),
('Dr. Varduhi Grigoryan',   'varduhi.grigoryan@dental.am',  'dentist'),
('Dr. Tigran Sargsyan',     'tigran.sargsyan@dental.am',    'dentist'),
('Dr. Narine Hovhannisyan', 'narine.hovhannisyan@dental.am','dentist'),
('Dr. Gevorg Mkrtchyan',    'gevorg.mkrtchyan@dental.am',   'dentist'),
('Dr. Lusine Avagyan',      'lusine.avagyan@dental.am',     'dentist'),
('Dr. Hayk Danielyan',      'hayk.danielyan@dental.am',     'dentist'),
('Mariam Asatryan',         'mariam.asatryan@dental.am',    'assistant'),
('Sona Karapetyan',         'sona.karapetyan@dental.am',    'assistant'),
('Lilit Abrahamyan',        'lilit.abrahamyan@dental.am',   'assistant'),
('Narek Galstyan',          'narek.galstyan@dental.am',     'assistant'),
('Anna Baghdasaryan',       'anna.baghdasaryan@dental.am',  'assistant'),
('Karen Hovhannisyan',      'karen.hovhannisyan@dental.am', 'assistant'),
('Tatevik Simonyan',        'tatevik.simonyan@dental.am',   'assistant'),
('Arpi Nazaryan',           'arpi.nazaryan@dental.am',      'assistant'),
('Admin Vardanyan',         'admin1@dental.am',              'admin'),
('Admin Petrosyan',         'admin2@dental.am',              'admin'),
('Dr. Mane Ghazaryan',      'mane.ghazaryan@dental.am',     'dentist'),
('Dr. Artak Martirosyan',   'artak.martirosyan@dental.am',  'dentist'),
('Dr. Silva Stepanyan',     'silva.stepanyan@dental.am',    'dentist'),
('Dr. Davit Harutyunyan',   'davit.harutyunyan@dental.am',  'dentist'),
('Kristine Poghosyan',      'kristine.poghosyan@dental.am', 'assistant'),
('Ruzanna Melkonyan',       'ruzanna.melkonyan@dental.am',  'assistant'),
('Ashot Grigoryan',         'ashot.grigoryan@dental.am',    'assistant'),
('Nvard Khachaturyan',      'nvard.khachaturyan@dental.am', 'assistant'),
('Dr. Aram Musheghyan',     'aram.musheghyan@dental.am',    'dentist'),
('Dr. Gayane Avetisyan',    'gayane.avetisyan@dental.am',   'dentist'),
('Gohar Ohanyan',           'gohar.ohanyan@dental.am',      'assistant'),
('Tigran Zakharyan',        'tigran.zakharyan@dental.am',   'assistant'),
('Dr. Hripsime Grigoryan',  'hripsime.grigoryan@dental.am', 'dentist'),
('Dr. Levon Barseghyan',    'levon.barseghyan@dental.am',   'dentist'),
('Anahit Karapetyan',       'anahit.karapetyan@dental.am',  'assistant'),
('Vahan Sargsyan',          'vahan.sargsyan@dental.am',     'assistant'),
('Dr. Nona Davtyan',        'nona.davtyan@dental.am',       'dentist'),
('Dr. Arsen Petrosyan',     'arsen.petrosyan@dental.am',    'dentist'),
('Liana Hovhannisyan',      'liana.hovhannisyan@dental.am', 'assistant'),
('Hasmik Mkrtchyan',        'hasmik.mkrtchyan@dental.am',   'assistant'),
('Admin Simonyan',          'admin3@dental.am',              'admin'),
('Dr. Ani Gevorgyan',       'ani.gevorgyan@dental.am',      'dentist'),
('Dr. Samvel Nalbandyan',   'samvel.nalbandyan@dental.am',  'dentist'),
('Marine Asatryan',         'marine.asatryan@dental.am',    'assistant'),
('Arman Hakobyan',          'arman.hakobyan@dental.am',     'assistant'),
('Dr. Elina Vardanyan',     'elina.vardanyan@dental.am',    'dentist'),
('Dr. Raffi Danielyan',     'raffi.danielyan@dental.am',    'dentist');

-- =============================================
-- 2. PROFILES (45 rows — one per user)
-- =============================================

INSERT INTO profiles (user_id, phone, avatar_url, subscription_plan) VALUES
(1,  '+374 91 100001', 'https://cdn.dental.am/avatars/1.jpg',  'pro'),
(2,  '+374 91 100002', 'https://cdn.dental.am/avatars/2.jpg',  'pro'),
(3,  '+374 91 100003', 'https://cdn.dental.am/avatars/3.jpg',  'basic'),
(4,  '+374 91 100004', 'https://cdn.dental.am/avatars/4.jpg',  'pro'),
(5,  '+374 91 100005', 'https://cdn.dental.am/avatars/5.jpg',  'enterprise'),
(6,  '+374 91 100006', 'https://cdn.dental.am/avatars/6.jpg',  'basic'),
(7,  '+374 91 100007', 'https://cdn.dental.am/avatars/7.jpg',  'pro'),
(8,  '+374 91 100008', 'https://cdn.dental.am/avatars/8.jpg',  'basic'),
(9,  '+374 93 200001', NULL,                                    'basic'),
(10, '+374 93 200002', NULL,                                    'basic'),
(11, '+374 93 200003', NULL,                                    'basic'),
(12, '+374 93 200004', NULL,                                    'basic'),
(13, '+374 93 200005', NULL,                                    'basic'),
(14, '+374 93 200006', NULL,                                    'basic'),
(15, '+374 93 200007', NULL,                                    'basic'),
(16, '+374 93 200008', NULL,                                    'basic'),
(17, '+374 77 300001', NULL,                                    'enterprise'),
(18, '+374 77 300002', NULL,                                    'enterprise'),
(19, '+374 91 100019', 'https://cdn.dental.am/avatars/19.jpg', 'pro'),
(20, '+374 91 100020', 'https://cdn.dental.am/avatars/20.jpg', 'basic'),
(21, '+374 91 100021', 'https://cdn.dental.am/avatars/21.jpg', 'pro'),
(22, '+374 91 100022', 'https://cdn.dental.am/avatars/22.jpg', 'pro'),
(23, '+374 93 200023', NULL,                                    'basic'),
(24, '+374 93 200024', NULL,                                    'basic'),
(25, '+374 93 200025', NULL,                                    'basic'),
(26, '+374 93 200026', NULL,                                    'basic'),
(27, '+374 91 100027', 'https://cdn.dental.am/avatars/27.jpg', 'pro'),
(28, '+374 91 100028', 'https://cdn.dental.am/avatars/28.jpg', 'basic'),
(29, '+374 93 200029', NULL,                                    'basic'),
(30, '+374 93 200030', NULL,                                    'basic'),
(31, '+374 91 100031', 'https://cdn.dental.am/avatars/31.jpg', 'enterprise'),
(32, '+374 91 100032', 'https://cdn.dental.am/avatars/32.jpg', 'pro'),
(33, '+374 93 200033', NULL,                                    'basic'),
(34, '+374 93 200034', NULL,                                    'basic'),
(35, '+374 91 100035', 'https://cdn.dental.am/avatars/35.jpg', 'basic'),
(36, '+374 91 100036', 'https://cdn.dental.am/avatars/36.jpg', 'pro'),
(37, '+374 93 200037', NULL,                                    'basic'),
(38, '+374 93 200038', NULL,                                    'basic'),
(39, '+374 77 300039', NULL,                                    'enterprise'),
(40, '+374 91 100040', 'https://cdn.dental.am/avatars/40.jpg', 'pro'),
(41, '+374 91 100041', 'https://cdn.dental.am/avatars/41.jpg', 'basic'),
(42, '+374 93 200042', NULL,                                    'basic'),
(43, '+374 93 200043', NULL,                                    'basic'),
(44, '+374 91 100044', 'https://cdn.dental.am/avatars/44.jpg', 'pro'),
(45, '+374 91 100045', 'https://cdn.dental.am/avatars/45.jpg', 'pro');

-- =============================================
-- 3. PATIENTS (45 rows)
-- =============================================

INSERT INTO patients (dentist_id, first_name, last_name, phone, email, date_of_birth, gender, notes) VALUES
(1, 'Mher',      'Petrosyan',    '+374 99 501001', 'mher.p@mail.am',      '1990-03-14', 'male',   NULL),
(1, 'Anahit',    'Sargsyan',     '+374 99 501002', 'anahit.s@mail.am',    '1985-07-22', 'female', 'Sensitive gums'),
(1, 'Davit',     'Ghazaryan',    '+374 99 501003', 'davit.g@mail.am',     '1978-11-05', 'male',   NULL),
(2, 'Lena',      'Harutyunyan',  '+374 99 501004', 'lena.h@mail.am',      '1995-01-30', 'female', NULL),
(2, 'Gor',       'Mkrtchyan',    '+374 99 501005', 'gor.m@mail.am',       '1988-09-18', 'male',   'Bruxism'),
(2, 'Seda',      'Karapetyan',   '+374 99 501006', 'seda.k@mail.am',      '1972-04-27', 'female', NULL),
(3, 'Artur',     'Hovhannisyan', '+374 99 501007', 'artur.h@mail.am',     '1993-06-12', 'male',   NULL),
(3, 'Nune',      'Poghosyan',    '+374 99 501008', 'nune.p@mail.am',      '1980-12-03', 'female', 'Dental anxiety'),
(3, 'Samvel',    'Avagyan',      '+374 99 501009', 'samvel.a@mail.am',    '1967-08-19', 'male',   NULL),
(4, 'Mariam',    'Danielyan',    '+374 99 501010', 'mariam.d@mail.am',    '1999-02-28', 'female', NULL),
(4, 'Narek',     'Galstyan',     '+374 99 501011', 'narek.g@mail.am',     '1991-10-07', 'male',   'Penicillin allergy'),
(4, 'Ani',       'Stepanyan',    '+374 99 501012', 'ani.s@mail.am',       '1984-05-15', 'female', NULL),
(5, 'Vahan',     'Nazaryan',     '+374 99 501013', 'vahan.n@mail.am',     '1976-03-21', 'male',   NULL),
(5, 'Kristine',  'Abrahamyan',   '+374 99 501014', 'kristine.a@mail.am',  '2000-11-09', 'female', NULL),
(5, 'Tigran',    'Simonyan',     '+374 99 501015', 'tigran.s@mail.am',    '1969-07-14', 'male',   'Hypertension'),
(6, 'Gohar',     'Baghdasaryan', '+374 99 501016', 'gohar.b@mail.am',     '1994-09-25', 'female', NULL),
(6, 'Armen',     'Melkonyan',    '+374 99 501017', 'armen.m@mail.am',     '1982-01-17', 'male',   NULL),
(6, 'Lusine',    'Zakharyan',    '+374 99 501018', 'lusine.z@mail.am',    '1988-06-30', 'female', 'Diabetes type 2'),
(7, 'Hayk',      'Khachaturyan', '+374 99 501019', 'hayk.kh@mail.am',     '1975-04-08', 'male',   NULL),
(7, 'Tatevik',   'Ohanyan',      '+374 99 501020', 'tatevik.o@mail.am',   '1997-12-22', 'female', NULL),
(7, 'Gevorg',    'Barseghyan',   '+374 99 501021', 'gevorg.b@mail.am',    '1963-08-11', 'male',   'Hip replacement — antibiotic prophylaxis'),
(8, 'Ruzanna',   'Davtyan',      '+374 99 501022', 'ruzanna.d@mail.am',   '1990-02-04', 'female', NULL),
(8, 'Ashot',     'Avetisyan',    '+374 99 501023', 'ashot.av@mail.am',    '1986-10-16', 'male',   NULL),
(8, 'Nvard',     'Nalbandyan',   '+374 99 501024', 'nvard.n@mail.am',     '1979-05-29', 'female', NULL),
(1, 'Ararat',    'Vardanyan',    '+374 99 501025', 'ararat.v@mail.am',    '1992-07-03', 'male',   NULL),
(2, 'Lilit',     'Musheghyan',   '+374 99 501026', 'lilit.m@mail.am',     '1987-03-18', 'female', 'Latex allergy'),
(3, 'Edgar',     'Grigoryan',    '+374 99 501027', 'edgar.gr@mail.am',    '1974-11-27', 'male',   NULL),
(4, 'Tamara',    'Hakobyan',     '+374 99 501028', 'tamara.h@mail.am',    '1998-08-14', 'female', NULL),
(5, 'Raffi',     'Petrosyan',    '+374 99 501029', 'raffi.p@mail.am',     '1965-01-09', 'male',   'Blood thinner medication'),
(6, 'Sylva',     'Asatryan',     '+374 99 501030', 'sylva.as@mail.am',    '1983-06-06', 'female', NULL),
(7, 'Hmayak',    'Martirosyan',  '+374 99 501031', 'hmayak.m@mail.am',    '1958-09-23', 'male',   'Pacemaker'),
(8, 'Arev',      'Gevorgyan',    '+374 99 501032', 'arev.gev@mail.am',    '1996-04-01', 'female', NULL),
(1, 'Vardan',    'Harutyunyan',  '+374 99 501033', 'vardan.har@mail.am',  '1971-12-15', 'male',   NULL),
(2, 'Shoghik',   'Karapetyan',   '+374 99 501034', 'shoghik.k@mail.am',   '2001-03-27', 'female', NULL),
(3, 'Benik',     'Stepanyan',    '+374 99 501035', 'benik.st@mail.am',    '1968-10-04', 'male',   'Aspirin allergy'),
(4, 'Marine',    'Poghosyan',    '+374 99 501036', 'marine.pog@mail.am',  '1993-07-19', 'female', NULL),
(5, 'Grigor',    'Avagyan',      '+374 99 501037', 'grigor.av@mail.am',   '1981-02-11', 'male',   NULL),
(6, 'Hayarpi',   'Galstyan',     '+374 99 501038', 'hayarpi.gal@mail.am', '1989-05-07', 'female', 'Osteoporosis'),
(7, 'Nerses',    'Nazaryan',     '+374 99 501039', 'nerses.naz@mail.am',  '1977-08-30', 'male',   NULL),
(8, 'Arpine',    'Danielyan',    '+374 99 501040', 'arpine.dan@mail.am',  '2002-01-13', 'female', NULL),
(1, 'Minas',     'Abrahamyan',   '+374 99 501041', 'minas.abr@mail.am',   '1973-06-22', 'male',   NULL),
(2, 'Parandzem', 'Simonyan',     '+374 99 501042', 'parandzem.s@mail.am', '1995-11-05', 'female', NULL),
(3, 'Artavazd',  'Baghdasaryan', '+374 99 501043', 'artavazd.b@mail.am',  '1984-04-16', 'male',   NULL),
(4, 'Knarik',    'Melkonyan',    '+374 99 501044', 'knarik.mel@mail.am',  '1970-09-08', 'female', 'Thyroid condition'),
(5, 'Sargis',    'Hovhannisyan', '+374 99 501045', 'sargis.hov@mail.am',  '1987-12-29', 'male',   NULL);

-- =============================================
-- 4. MEDICAL HISTORY (45 rows)
-- =============================================

INSERT INTO medical_history (patient_id, condition_type, description) VALUES
(2,  'allergy',         'Allergic to ibuprofen — avoid NSAIDs'),
(5,  'chronic_disease', 'Bruxism — uses night guard'),
(8,  'chronic_disease', 'Severe dental anxiety — requires sedation protocol'),
(11, 'allergy',         'Penicillin allergy — use alternative antibiotics'),
(15, 'chronic_disease', 'Hypertension — monitor BP before procedures'),
(18, 'chronic_disease', 'Type 2 diabetes — healing may be slower'),
(21, 'surgery',         'Hip replacement 2019 — requires antibiotic prophylaxis'),
(26, 'allergy',         'Latex allergy — use latex-free gloves and materials'),
(29, 'medication',      'Warfarin (blood thinner) — consult physician before extractions'),
(31, 'chronic_disease', 'Pacemaker — avoid ultrasonic scalers'),
(35, 'allergy',         'Aspirin allergy — avoid aspirin-based analgesics'),
(38, 'chronic_disease', 'Osteoporosis — on bisphosphonates, risk of osteonecrosis'),
(44, 'chronic_disease', 'Hypothyroidism — on levothyroxine'),
(1,  'surgery',         'Wisdom tooth extraction 2018 — uneventful'),
(3,  'chronic_disease', 'Mild asthma — has inhaler'),
(4,  'medication',      'Oral contraceptives — note antibiotic interaction'),
(6,  'surgery',         'Tonsillectomy 2010'),
(7,  'allergy',         'Chlorhexidine sensitivity — minor rash reported'),
(9,  'chronic_disease', 'GERD — acid erosion risk on posterior teeth'),
(10, 'medication',      'Metformin for blood sugar control'),
(12, 'chronic_disease', 'Dry mouth (xerostomia) — increased caries risk'),
(13, 'surgery',         'Jaw fracture repair 2015 — has titanium plate'),
(14, 'allergy',         'Codeine allergy — avoid opioid analgesics'),
(16, 'chronic_disease', 'Anemia — paleness of mucosa may mask signs'),
(17, 'medication',      'Beta-blockers for heart condition'),
(19, 'chronic_disease', 'Epilepsy — well controlled on medication'),
(20, 'allergy',         'Sulfa drug allergy'),
(22, 'surgery',         'C-section 2021 — general health good'),
(23, 'chronic_disease', 'Chronic sinusitis — affects upper molar treatment'),
(24, 'medication',      'Alendronate for bone density'),
(25, 'chronic_disease', 'Mild anxiety disorder — premedication may be needed'),
(27, 'surgery',         'Appendectomy 2016 — no dental relevance'),
(28, 'allergy',         'Amoxicillin allergy — confirmed by immunologist'),
(30, 'chronic_disease', 'Sjögren syndrome — severe dry mouth'),
(32, 'medication',      'Antidepressants — dry mouth side effect'),
(33, 'chronic_disease', 'HIV positive — stable, standard precautions'),
(34, 'allergy',         'Eugenol sensitivity — avoid ZOE materials'),
(36, 'chronic_disease', 'Pregnancy (2nd trimester) — defer elective X-rays'),
(37, 'medication',      'Calcium channel blockers — gingival hyperplasia risk'),
(39, 'surgery',         'Cardiac stent 2020 — dual antiplatelet therapy'),
(40, 'chronic_disease', 'Crohn disease — oral ulcers possible'),
(41, 'allergy',         'Fluoride sensitivity — use alternative products'),
(42, 'medication',      'Steroids (asthma inhaler) — rinse after use'),
(43, 'chronic_disease', 'Celiac disease — oral manifestations possible'),
(45, 'surgery',         'Knee arthroscopy 2022 — no dental relevance');

-- =============================================
-- 5. SERVICES (20 rows — procedure catalog)
-- =============================================

INSERT INTO services (name, category, default_cost, duration_minutes, description) VALUES
('Dental Examination',           'diagnostic',    5000.00,  30,  'Full oral examination with charting'),
('Panoramic X-Ray',              'diagnostic',    8000.00,  15,  'Full-mouth panoramic radiograph'),
('Periapical X-Ray',             'diagnostic',    2500.00,  10,  'Single tooth radiograph'),
('Professional Cleaning',        'preventive',    12000.00, 45,  'Scaling and polishing'),
('Fluoride Treatment',           'preventive',    4000.00,  20,  'Topical fluoride application'),
('Fissure Sealant',              'preventive',    5000.00,  30,  'Sealant applied per tooth'),
('Composite Filling',            'restorative',   18000.00, 45,  'Tooth-colored resin restoration'),
('Amalgam Filling',              'restorative',   12000.00, 40,  'Silver amalgam restoration'),
('Root Canal Treatment',         'restorative',   65000.00, 90,  'Endodontic therapy single canal'),
('Dental Crown',                 'restorative',   85000.00, 120, 'Full coverage porcelain crown'),
('Tooth Extraction (Simple)',    'surgical',      15000.00, 30,  'Routine non-surgical extraction'),
('Tooth Extraction (Surgical)',  'surgical',      35000.00, 60,  'Surgical removal, includes suturing'),
('Wisdom Tooth Removal',         'surgical',      45000.00, 75,  'Third molar surgical extraction'),
('Dental Implant',               'surgical',      250000.00,120, 'Titanium implant fixture placement'),
('Teeth Whitening',              'cosmetic',      45000.00, 60,  'In-office bleaching procedure'),
('Dental Veneer',                'cosmetic',      95000.00, 90,  'Porcelain veneer per tooth'),
('Fixed Bridge',                 'restorative',   180000.00,150, '3-unit porcelain fused to metal bridge'),
('Removable Denture (Full)',     'restorative',   120000.00,60,  'Complete upper or lower denture'),
('Orthodontic Consultation',     'orthodontic',   10000.00, 45,  'Braces or aligner assessment'),
('Periodontal Deep Cleaning',    'preventive',    25000.00, 60,  'Scaling and root planing per quadrant'),
('Night Guard (Bruxism)',        'preventive',    30000.00, 30,  'Custom occlusal splint fabrication'),
('Inlay (Ceramic)',              'restorative',   55000.00, 60,  'Indirect ceramic inlay restoration'),
('Onlay (Ceramic)',              'restorative',   65000.00, 60,  'Indirect ceramic onlay restoration'),
('Post and Core Build-up',      'restorative',   25000.00, 45,  'Fiber post and composite core'),
('Bone Graft',                   'surgical',      80000.00, 60,  'Bone augmentation for implant site'),
('Sinus Lift',                   'surgical',     120000.00, 90,  'Maxillary sinus floor elevation'),
('Gum Contouring',               'cosmetic',      40000.00, 45,  'Aesthetic gingival reshaping'),
('Dental Bonding',               'cosmetic',      15000.00, 30,  'Composite resin bonding per tooth'),
('Space Maintainer',             'orthodontic',   20000.00, 30,  'Fixed space maintainer for pediatric patient'),
('Retainer (Removable)',         'orthodontic',   25000.00, 30,  'Hawley or clear retainer'),
('Temporary Crown',              'restorative',   15000.00, 30,  'Acrylic provisional crown'),
('Bite Analysis',                'diagnostic',    10000.00, 30,  'Occlusal analysis and bite registration'),
('Oral Cancer Screening',       'diagnostic',     6000.00, 20,  'Visual and tactile examination for lesions'),
('Pulp Vitality Test',          'diagnostic',     3000.00, 10,  'Electric or thermal pulp testing'),
('Occlusal Adjustment',         'restorative',    8000.00, 30,  'Selective grinding to balance bite'),
('Tooth Splinting',             'restorative',   12000.00, 30,  'Fiber splint for mobile teeth'),
('Irrigation and Drainage',     'surgical',      10000.00, 20,  'Abscess incision and drainage'),
('Palatal Expander',            'orthodontic',   45000.00, 45,  'Rapid maxillary expansion appliance'),
('Mouth Guard (Sport)',         'preventive',    18000.00, 20,  'Custom athletic mouth protector'),
('Desensitizing Treatment',     'preventive',     5000.00, 15,  'Application of desensitizing agent'),
('Stainless Steel Crown',       'restorative',   20000.00, 30,  'Prefabricated crown for primary teeth');

-- =============================================
-- 6. APPOINTMENTS (45 rows)
-- =============================================

INSERT INTO appointments (dentist_id, patient_id, service_id, title, start_time, end_time, status, notes) VALUES
(1, 1,  1,  'Routine checkup',           '2024-01-08 09:00', '2024-01-08 09:30', 'completed',  NULL),
(1, 2,  4,  'Cleaning visit',            '2024-01-08 10:00', '2024-01-08 10:45', 'completed',  'Sensitive gums — use light pressure'),
(1, 3,  7,  'Filling — tooth 14',        '2024-01-09 09:00', '2024-01-09 09:45', 'completed',  NULL),
(2, 4,  1,  'New patient exam',          '2024-01-09 11:00', '2024-01-09 11:30', 'completed',  NULL),
(2, 5,  9,  'Root canal — tooth 36',     '2024-01-10 09:00', '2024-01-10 10:30', 'completed',  'Bruxism patient — discuss night guard'),
(2, 6,  4,  'Scaling',                   '2024-01-10 11:00', '2024-01-10 11:45', 'completed',  NULL),
(3, 7,  11, 'Extraction — tooth 48',     '2024-01-11 09:00', '2024-01-11 09:30', 'completed',  NULL),
(3, 8,  1,  'Checkup',                   '2024-01-11 10:00', '2024-01-11 10:30', 'completed',  'Anxious patient — explain each step'),
(3, 9,  2,  'Panoramic X-ray',           '2024-01-12 09:00', '2024-01-12 09:15', 'completed',  NULL),
(4, 10, 1,  'Routine exam',              '2024-01-12 10:00', '2024-01-12 10:30', 'completed',  NULL),
(4, 11, 7,  'Composite filling',         '2024-01-15 09:00', '2024-01-15 09:45', 'completed',  'Penicillin allergy — noted'),
(4, 12, 20, 'Deep cleaning — Q1/Q2',     '2024-01-15 11:00', '2024-01-15 12:00', 'completed',  NULL),
(5, 13, 10, 'Crown prep — tooth 26',     '2024-01-16 09:00', '2024-01-16 11:00', 'completed',  NULL),
(5, 14, 5,  'Fluoride treatment',        '2024-01-16 11:30', '2024-01-16 11:50', 'completed',  NULL),
(5, 15, 4,  'Cleaning',                  '2024-01-17 09:00', '2024-01-17 09:45', 'completed',  'Check BP before procedure'),
(6, 16, 15, 'Whitening',                 '2024-01-17 10:00', '2024-01-17 11:00', 'completed',  NULL),
(6, 17, 1,  'Exam',                      '2024-01-18 09:00', '2024-01-18 09:30', 'completed',  NULL),
(6, 18, 9,  'Root canal — tooth 46',     '2024-01-18 10:00', '2024-01-18 11:30', 'completed',  'Diabetic patient — morning appt preferred'),
(7, 19, 11, 'Extraction',                '2024-01-19 09:00', '2024-01-19 09:30', 'completed',  NULL),
(7, 20, 6,  'Fissure sealants',          '2024-01-19 10:00', '2024-01-19 10:30', 'completed',  NULL),
(7, 21, 4,  'Scaling',                   '2024-01-22 09:00', '2024-01-22 09:45', 'completed',  'Antibiotic prophylaxis given before'),
(8, 22, 7,  'Filling',                   '2024-01-22 10:00', '2024-01-22 10:45', 'completed',  NULL),
(8, 23, 1,  'Checkup',                   '2024-01-23 09:00', '2024-01-23 09:30', 'completed',  NULL),
(8, 24, 16, 'Veneer consultation',       '2024-01-23 10:00', '2024-01-23 10:45', 'completed',  NULL),
(1, 25, 9,  'Root canal',                '2024-01-24 09:00', '2024-01-24 10:30', 'completed',  NULL),
(2, 26, 12, 'Surgical extraction',       '2024-01-24 11:00', '2024-01-24 12:00', 'completed',  'Latex-free setup required'),
(3, 27, 10, 'Crown — tooth 16',          '2024-01-25 09:00', '2024-01-25 11:00', 'completed',  NULL),
(4, 28, 1,  'New patient exam',          '2024-01-25 11:00', '2024-01-25 11:30', 'completed',  NULL),
(5, 29, 11, 'Extraction',                '2024-01-26 09:00', '2024-01-26 09:30', 'completed',  'Blood thinner — INR checked prior'),
(6, 30, 4,  'Cleaning',                  '2024-01-26 10:00', '2024-01-26 10:45', 'completed',  NULL),
(7, 31, 4,  'Manual scaling only',       '2024-01-29 09:00', '2024-01-29 09:45', 'completed',  'No ultrasonic — pacemaker'),
(8, 32, 15, 'Whitening session',         '2024-01-29 10:00', '2024-01-29 11:00', 'completed',  NULL),
(1, 33, 7,  'Filling — tooth 25',        '2024-01-30 09:00', '2024-01-30 09:45', 'completed',  NULL),
(2, 34, 1,  'Checkup',                   '2024-01-30 10:00', '2024-01-30 10:30', 'completed',  NULL),
(3, 35, 11, 'Simple extraction',         '2024-01-31 09:00', '2024-01-31 09:30', 'completed',  'Aspirin allergy — avoid aspirin'),
(4, 36, 2,  'Panoramic X-ray',           '2024-01-31 10:00', '2024-01-31 10:15', 'completed',  NULL),
(5, 37, 4,  'Scaling',                   '2024-02-01 09:00', '2024-02-01 09:45', 'completed',  NULL),
(6, 38, 20, 'Perio deep clean',          '2024-02-01 10:00', '2024-02-01 11:00', 'completed',  'Osteoporosis — bisphosphonate noted'),
(7, 39, 1,  'Exam',                      '2024-02-02 09:00', '2024-02-02 09:30', 'cancelled',  'Patient called to cancel'),
(8, 40, 9,  'Root canal — tooth 37',     '2024-02-02 10:00', '2024-02-02 11:30', 'completed',  NULL),
(1, 41, 14, 'Implant consultation',      '2024-02-05 09:00', '2024-02-05 10:00', 'completed',  NULL),
(2, 42, 7,  'Filling',                   '2024-02-05 11:00', '2024-02-05 11:45', 'completed',  NULL),
(3, 43, 1,  'Checkup',                   '2024-02-06 09:00', '2024-02-06 09:30', 'scheduled',  NULL),
(4, 44, 4,  'Cleaning',                  '2024-02-06 10:00', '2024-02-06 10:45', 'scheduled',  NULL),
(5, 45, 19, 'Ortho consultation',        '2024-02-07 09:00', '2024-02-07 09:45', 'scheduled',  NULL);

-- =============================================
-- 7. VISITS (45 rows)
-- =============================================

INSERT INTO visits (patient_id, dentist_id, appointment_id, visit_date, chief_complaint, diagnosis, status) VALUES
(1,  1, 1,  '2024-01-08 09:00', 'Routine checkup',               'No active caries. Mild plaque buildup.',                         'completed'),
(2,  1, 2,  '2024-01-08 10:00', 'Gum bleeding during brushing',  'Gingivitis, Stage I.',                                           'completed'),
(3,  1, 3,  '2024-01-09 09:00', 'Tooth sensitivity',             'Caries on tooth 14, moderate depth.',                            'completed'),
(4,  2, 4,  '2024-01-09 11:00', 'New patient — full assessment', 'Healthy dentition, two early caries noted.',                     'completed'),
(5,  2, 5,  '2024-01-10 09:00', 'Severe toothache — tooth 36',   'Irreversible pulpitis tooth 36.',                                'completed'),
(6,  2, 6,  '2024-01-10 11:00', 'Routine cleaning',              'Moderate supragingival calculus.',                               'completed'),
(7,  3, 7,  '2024-01-11 09:00', 'Wisdom tooth pain',             'Pericoronitis around tooth 48.',                                 'completed'),
(8,  3, 8,  '2024-01-11 10:00', 'Anxiety checkup',               'No new caries. Previous restorations intact.',                   'completed'),
(9,  3, 9,  '2024-01-12 09:00', 'Annual panoramic review',       'Bone levels within normal limits. No pathology.',                'completed'),
(10, 4, 10, '2024-01-12 10:00', 'Routine exam',                  'Small caries on tooth 17.',                                      'completed'),
(11, 4, 11, '2024-01-15 09:00', 'Broken filling',                'Fractured composite on tooth 24.',                               'completed'),
(12, 4, 12, '2024-01-15 11:00', 'Bleeding gums, bad breath',     'Chronic periodontitis, generalized Stage II.',                   'completed'),
(13, 5, 13, '2024-01-16 09:00', 'Tooth 26 — previous RCT',       'Failed endodontic treatment, need crown.',                       'completed'),
(14, 5, 14, '2024-01-16 11:30', 'Caries prevention',             'High caries risk patient — fluoride indicated.',                 'completed'),
(15, 5, 15, '2024-01-17 09:00', 'Routine cleaning',              'Heavy calculus, hypertensive — BP 145/90.',                      'completed'),
(16, 6, 16, '2024-01-17 10:00', 'Teeth discoloration',           'Extrinsic staining, patient desires whitening.',                 'completed'),
(17, 6, 17, '2024-01-18 09:00', 'Routine exam',                  'Three caries detected — teeth 15, 25, 35.',                     'completed'),
(18, 6, 18, '2024-01-18 10:00', 'Toothache — lower left',        'Necrotic pulp tooth 46. Root canal indicated.',                  'completed'),
(19, 7, 19, '2024-01-19 09:00', 'Pain lower right',              'Periodontally hopeless tooth 45 — extraction indicated.',        'completed'),
(20, 7, 20, '2024-01-19 10:00', 'Prevention visit',              'Deep fissures on newly erupted 16, 26, 36, 46.',                 'completed'),
(21, 7, 21, '2024-01-22 09:00', 'Routine cleaning',              'Moderate calculus. Antibiotic prophylaxis administered.',        'completed'),
(22, 8, 22, '2024-01-22 10:00', 'Tooth discomfort',              'Secondary caries under old amalgam — tooth 37.',                 'completed'),
(23, 8, 23, '2024-01-23 09:00', 'Routine checkup',               'No caries. Mild attrition noted.',                               'completed'),
(24, 8, 24, '2024-01-23 10:00', 'Cosmetic inquiry',              'Patient interested in anterior veneers.',                        'completed'),
(25, 1, 25, '2024-01-24 09:00', 'Toothache — upper right',       'Irreversible pulpitis tooth 16.',                                'completed'),
(26, 2, 26, '2024-01-24 11:00', 'Impacted lower molar',          'Impacted tooth 38 — surgical removal needed.',                   'completed'),
(27, 3, 27, '2024-01-25 09:00', 'Crown replacement',             'Old crown on tooth 16 — recurrent caries margin.',               'completed'),
(28, 4, 28, '2024-01-25 11:00', 'New patient exam',              'Good oral hygiene. One small caries tooth 46.',                  'completed'),
(29, 5, 29, '2024-01-26 09:00', 'Loose tooth',                   'Tooth 35 — Grade III mobility, extraction indicated.',           'completed'),
(30, 6, 30, '2024-01-26 10:00', 'Dry mouth & gum sensitivity',   'Xerostomia related gingivitis — Sjögren noted.',                 'completed'),
(31, 7, 31, '2024-01-29 09:00', 'Routine cleaning',              'Calculus removed with hand instruments only.',                   'completed'),
(32, 8, 32, '2024-01-29 10:00', 'Whitening session',             'Pre-whitening assessment — no contraindications.',               'completed'),
(33, 1, 33, '2024-01-30 09:00', 'Broken tooth',                  'Fractured tooth 25 — composite restoration feasible.',          'completed'),
(34, 2, 34, '2024-01-30 10:00', 'Routine checkup',               'Two small interproximal caries — teeth 13, 23.',                 'completed'),
(35, 3, 35, '2024-01-31 09:00', 'Painful tooth',                 'Non-restorable tooth 36 — extraction indicated.',                'completed'),
(36, 4, 36, '2024-01-31 10:00', 'X-ray review',                  'Bone levels stable. Wisdom teeth asymptomatic.',                 'completed'),
(37, 5, 37, '2024-02-01 09:00', 'Routine scaling',               'Mild gingivitis. Good oral hygiene overall.',                    'completed'),
(38, 6, 38, '2024-02-01 10:00', 'Gum disease treatment',         'Stage III periodontitis. Bisphosphonate noted — proceed carefully.','completed'),
(40, 8, 40, '2024-02-02 10:00', 'Severe toothache — lower left', 'Acute apical periodontitis tooth 37.',                          'completed'),
(41, 1, 41, '2024-02-05 09:00', 'Implant inquiry',               'Missing tooth 46 — implant placement planned.',                  'completed'),
(42, 2, 42, '2024-02-05 11:00', 'Chipped tooth',                 'Enamel fracture tooth 11 — composite restoration.',              'completed'),
(25, 1, NULL,'2024-02-10 09:00', 'Post-RCT follow-up',           'Tooth 16 healing well. Crown prep today.',                       'completed'),
(11, 4, NULL,'2024-02-12 09:00', 'Follow-up filling',            'Tooth 22 caries detected on previous exam — restored.',         'completed'),
(17, 6, NULL,'2024-02-14 09:00', 'Multiple fillings visit',      'Caries on teeth 15, 25, 35 treated today.',                     'completed'),
(5,  2, NULL,'2024-02-20 09:00', 'Post-RCT review tooth 36',     'Healing well. Crown fabrication ordered.',                       'completed');

-- =============================================
-- 8. TREATMENTS (45 rows)
-- =============================================

INSERT INTO treatments (visit_id, patient_id, service_id, cost, status, notes) VALUES
(1,  1,  4,  12000.00, 'completed', NULL),
(2,  2,  4,  12000.00, 'completed', 'Light-touch scaling — sensitive gums'),
(3,  3,  7,  18000.00, 'completed', 'Class II composite tooth 14'),
(4,  4,  1,   5000.00, 'completed', NULL),
(5,  5,  9,  65000.00, 'completed', 'Root canal tooth 36 — 3 canals'),
(6,  6,  4,  12000.00, 'completed', NULL),
(7,  7,  11, 15000.00, 'completed', 'Extraction tooth 48'),
(8,  8,  1,   5000.00, 'completed', NULL),
(9,  9,  2,   8000.00, 'completed', NULL),
(10, 10, 1,   5000.00, 'completed', NULL),
(11, 11, 7,  18000.00, 'completed', 'Replace fractured composite tooth 24'),
(12, 12, 20, 25000.00, 'completed', 'Deep clean Q1 and Q2'),
(13, 13, 10, 85000.00, 'completed', 'Porcelain crown tooth 26'),
(14, 14, 5,   4000.00, 'completed', NULL),
(15, 15, 4,  12000.00, 'completed', NULL),
(16, 16, 15, 45000.00, 'completed', 'In-office whitening — 2 shades lighter'),
(17, 17, 1,   5000.00, 'completed', NULL),
(18, 18, 9,  65000.00, 'completed', 'Root canal tooth 46 — morning appointment'),
(19, 19, 11, 15000.00, 'completed', 'Extraction tooth 45'),
(20, 20, 6,  20000.00, 'completed', 'Sealants on 16, 26, 36, 46 — 4 teeth'),
(21, 21, 4,  12000.00, 'completed', 'Manual only — pacemaker patient'),
(22, 22, 7,  18000.00, 'completed', 'Replace old amalgam with composite tooth 37'),
(23, 23, 1,   5000.00, 'completed', NULL),
(24, 24, 16, 95000.00, 'planned',   'Veneer quote accepted — schedule prep'),
(25, 25, 9,  65000.00, 'completed', 'Root canal tooth 16 — 3 canals'),
(26, 26, 12, 35000.00, 'completed', 'Surgical extraction tooth 38 — latex-free'),
(27, 27, 10, 85000.00, 'completed', 'New crown tooth 16'),
(28, 28, 1,   5000.00, 'completed', NULL),
(29, 29, 11, 15000.00, 'completed', 'Extraction tooth 35 — INR checked'),
(30, 30, 20, 25000.00, 'completed', 'Perio clean — Sjögren patient'),
(31, 31, 4,  12000.00, 'completed', 'Hand instruments only'),
(32, 32, 15, 45000.00, 'completed', NULL),
(33, 33, 7,  18000.00, 'completed', 'Composite restoration tooth 25'),
(34, 34, 3,   2500.00, 'completed', 'Periapical X-ray teeth 13, 23'),
(35, 35, 11, 15000.00, 'completed', 'Extraction tooth 36 — aspirin allergy noted'),
(36, 36, 2,   8000.00, 'completed', NULL),
(37, 37, 4,  12000.00, 'completed', NULL),
(38, 38, 20, 25000.00, 'completed', 'Stage III perio — careful with bisphosphonate'),
(39, 40, 9,  65000.00, 'completed', 'Root canal tooth 37'),
(40, 41, 14,250000.00, 'planned',   'Implant fixture placement — awaiting scan'),
(41, 42, 7,  18000.00, 'completed', 'Composite enamel fracture tooth 11'),
(42, 25, 10, 85000.00, 'completed', 'Crown prep tooth 16 — post-RCT'),
(43, 11, 7,  18000.00, 'completed', 'Composite tooth 22'),
(44, 17, 7,  54000.00, 'completed', 'Three composites — teeth 15, 25, 35'),
(45, 5,  10, 85000.00, 'planned',   'Crown for tooth 36 post-RCT');

-- =============================================
-- 9. TREATMENT_TEETH (45 rows)
-- =============================================

INSERT INTO treatment_teeth (treatment_id, tooth_number, surface) VALUES
(1,  14, 'occlusal'),
(2,  11, NULL),
(2,  12, NULL),
(2,  13, NULL),
(3,  14, 'mesial'),
(4,  17, 'occlusal'),
(5,  36, NULL),
(6,  11, NULL),
(7,  48, NULL),
(8,  24, NULL),
(9,  25, NULL),
(10, 17, 'occlusal'),
(11, 24, 'distal'),
(12, 14, NULL),
(12, 15, NULL),
(13, 26, NULL),
(14, 16, NULL),
(14, 26, NULL),
(14, 36, NULL),
(14, 46, NULL),
(15, 16, NULL),
(16, 11, NULL),
(16, 12, NULL),
(16, 21, NULL),
(16, 22, NULL),
(17, 15, 'occlusal'),
(17, 25, 'occlusal'),
(17, 35, 'occlusal'),
(18, 46, NULL),
(19, 45, NULL),
(20, 16, 'occlusal'),
(20, 26, 'occlusal'),
(20, 36, 'occlusal'),
(20, 46, 'occlusal'),
(21, 18, NULL),
(21, 28, NULL),
(22, 37, 'occlusal'),
(25, 16, NULL),
(26, 38, NULL),
(27, 16, NULL),
(29, 35, NULL),
(33, 25, 'buccal'),
(35, 36, NULL),
(39, 37, NULL),
(42, 16, NULL),
(41, 11, 'buccal'),
(44, 15, 'occlusal'),
(44, 25, 'mesial');

-- =============================================
-- 10. INVOICES (45 rows)
-- =============================================

INSERT INTO invoices (visit_id, patient_id, issued_date, due_date, total_amount, discount, status) VALUES
(1,  1,  '2024-01-08', '2024-01-22', 12000.00,     0, 'paid'),
(2,  2,  '2024-01-08', '2024-01-22', 12000.00,     0, 'paid'),
(3,  3,  '2024-01-09', '2024-01-23', 18000.00,     0, 'paid'),
(4,  4,  '2024-01-09', '2024-01-23',  5000.00,     0, 'paid'),
(5,  5,  '2024-01-10', '2024-01-24', 65000.00,  5000, 'paid'),
(6,  6,  '2024-01-10', '2024-01-24', 12000.00,     0, 'paid'),
(7,  7,  '2024-01-11', '2024-01-25', 15000.00,     0, 'paid'),
(8,  8,  '2024-01-11', '2024-01-25',  5000.00,     0, 'paid'),
(9,  9,  '2024-01-12', '2024-01-26',  8000.00,     0, 'paid'),
(10, 10, '2024-01-12', '2024-01-26',  5000.00,     0, 'paid'),
(11, 11, '2024-01-15', '2024-01-29', 18000.00,     0, 'paid'),
(12, 12, '2024-01-15', '2024-01-29', 25000.00,  2500, 'paid'),
(13, 13, '2024-01-16', '2024-01-30', 85000.00,     0, 'paid'),
(14, 14, '2024-01-16', '2024-01-30',  4000.00,     0, 'paid'),
(15, 15, '2024-01-17', '2024-01-31', 12000.00,     0, 'paid'),
(16, 16, '2024-01-17', '2024-01-31', 45000.00,     0, 'paid'),
(17, 17, '2024-01-18', '2024-02-01',  5000.00,     0, 'paid'),
(18, 18, '2024-01-18', '2024-02-01', 65000.00, 10000, 'paid'),
(19, 19, '2024-01-19', '2024-02-02', 15000.00,     0, 'paid'),
(20, 20, '2024-01-19', '2024-02-02', 20000.00,  1000, 'paid'),
(21, 21, '2024-01-22', '2024-02-05', 12000.00,     0, 'paid'),
(22, 22, '2024-01-22', '2024-02-05', 18000.00,     0, 'paid'),
(23, 23, '2024-01-23', '2024-02-06',  5000.00,     0, 'paid'),
(24, 24, '2024-01-23', '2024-02-06', 95000.00,     0, 'issued'),
(25, 25, '2024-01-24', '2024-02-07', 65000.00,     0, 'paid'),
(26, 26, '2024-01-24', '2024-02-07', 35000.00,     0, 'paid'),
(27, 27, '2024-01-25', '2024-02-08', 85000.00,  5000, 'paid'),
(28, 28, '2024-01-25', '2024-02-08',  5000.00,     0, 'paid'),
(29, 29, '2024-01-26', '2024-02-09', 15000.00,     0, 'paid'),
(30, 30, '2024-01-26', '2024-02-09', 25000.00,     0, 'paid'),
(31, 31, '2024-01-29', '2024-02-12', 12000.00,     0, 'paid'),
(32, 32, '2024-01-29', '2024-02-12', 45000.00,     0, 'paid'),
(33, 33, '2024-01-30', '2024-02-13', 18000.00,     0, 'paid'),
(34, 34, '2024-01-30', '2024-02-13',  2500.00,     0, 'paid'),
(35, 35, '2024-01-31', '2024-02-14', 15000.00,     0, 'paid'),
(36, 36, '2024-01-31', '2024-02-14',  8000.00,     0, 'paid'),
(37, 37, '2024-02-01', '2024-02-15', 12000.00,     0, 'paid'),
(38, 38, '2024-02-01', '2024-02-15', 25000.00,     0, 'paid'),
(39, 40, '2024-02-02', '2024-02-16', 65000.00,     0, 'paid'),
(40, 41, '2024-02-05', '2024-02-19',250000.00,     0, 'issued'),
(41, 42, '2024-02-05', '2024-02-19', 18000.00,     0, 'paid'),
(42, 25, '2024-02-10', '2024-02-24', 85000.00,     0, 'paid'),
(43, 11, '2024-02-12', '2024-02-26', 18000.00,     0, 'paid'),
(44, 17, '2024-02-14', '2024-02-28', 54000.00,  4000, 'overdue'),
(45, 5,  '2024-02-20', '2024-03-05', 85000.00,     0, 'issued');

-- =============================================
-- 11. PAYMENTS (45 rows)
-- =============================================

INSERT INTO payments (invoice_id, patient_id, amount, method, payment_date, notes) VALUES
(1,  1,  12000.00, 'cash',     '2024-01-08', NULL),
(2,  2,  12000.00, 'card',     '2024-01-08', NULL),
(3,  3,  18000.00, 'cash',     '2024-01-09', NULL),
(4,  4,   5000.00, 'card',     '2024-01-09', NULL),
(5,  5,  60000.00, 'transfer', '2024-01-10', 'Discount of 5000 applied'),
(6,  6,  12000.00, 'cash',     '2024-01-10', NULL),
(7,  7,  15000.00, 'card',     '2024-01-11', NULL),
(8,  8,   5000.00, 'cash',     '2024-01-11', NULL),
(9,  9,   8000.00, 'card',     '2024-01-12', NULL),
(10, 10,  5000.00, 'cash',     '2024-01-12', NULL),
(11, 11, 18000.00, 'card',     '2024-01-15', NULL),
(12, 12, 22500.00, 'insurance','2024-01-15', 'Insurance covered partial — discount 2500'),
(13, 13, 85000.00, 'transfer', '2024-01-16', NULL),
(14, 14,  4000.00, 'cash',     '2024-01-16', NULL),
(15, 15, 12000.00, 'card',     '2024-01-17', NULL),
(16, 16, 45000.00, 'card',     '2024-01-17', NULL),
(17, 17,  5000.00, 'cash',     '2024-01-18', NULL),
(18, 18, 55000.00, 'insurance','2024-01-18', 'Insurance paid 55000, discount 10000 applied'),
(19, 19, 15000.00, 'cash',     '2024-01-19', NULL),
(20, 20, 19000.00, 'card',     '2024-01-19', 'Discount 1000 applied'),
(21, 21, 12000.00, 'cash',     '2024-01-22', NULL),
(22, 22, 18000.00, 'card',     '2024-01-22', NULL),
(23, 23,  5000.00, 'cash',     '2024-01-23', NULL),
(25, 25, 65000.00, 'transfer', '2024-01-24', NULL),
(26, 26, 35000.00, 'card',     '2024-01-24', NULL),
(27, 27, 80000.00, 'transfer', '2024-01-25', 'Discount 5000 applied'),
(28, 28,  5000.00, 'cash',     '2024-01-25', NULL),
(29, 29, 15000.00, 'card',     '2024-01-26', NULL),
(30, 30, 25000.00, 'insurance','2024-01-26', NULL),
(31, 31, 12000.00, 'cash',     '2024-01-29', NULL),
(32, 32, 45000.00, 'card',     '2024-01-29', NULL),
(33, 33, 18000.00, 'cash',     '2024-01-30', NULL),
(34, 34,  2500.00, 'cash',     '2024-01-30', NULL),
(35, 35, 15000.00, 'card',     '2024-01-31', NULL),
(36, 36,  8000.00, 'cash',     '2024-01-31', NULL),
(37, 37, 12000.00, 'card',     '2024-02-01', NULL),
(38, 38, 25000.00, 'insurance','2024-02-01', NULL),
(39, 40, 65000.00, 'transfer', '2024-02-02', NULL),
(41, 42, 18000.00, 'cash',     '2024-02-05', NULL),
(42, 25, 85000.00, 'transfer', '2024-02-10', NULL),
(43, 11, 18000.00, 'card',     '2024-02-12', NULL),
(44, 17, 25000.00, 'cash',     '2024-02-20', 'Partial payment — remaining 25000 overdue'),
(45, 5,  40000.00, 'card',     '2024-02-25', 'Partial deposit for crown fabrication'),
(9,  9,   8000.00, 'cash',     '2024-02-15', 'Second visit payment — cleaning follow-up'),
(10, 10,  5000.00, 'card',     '2024-02-17', 'Follow-up exam payment');


-- =============================================================================
-- =============================================================================
--                        DQL — SELECT QUERIES
-- =============================================================================
-- =============================================================================

-- =============================================
-- Q1. List all patients with their assigned dentist
-- =============================================
-- Relational Algebra:
-- τ_{dentist_name, last_name} (
--   π_{patient_id, patient_name, phone, email, gender, dentist_name} (
--     ρ_{dentist_name/full_name} (patients ⋈_{dentist_id = id} users)
--   )
-- )
SELECT
    p.id            AS patient_id,
    p.first_name + ' ' + p.last_name AS patient_name,
    p.phone,
    p.email,
    p.gender,
    u.full_name     AS dentist_name
FROM patients p
INNER JOIN users u ON p.dentist_id = u.id
ORDER BY u.full_name, p.last_name;

-- =============================================
-- Q2. Count of appointments per dentist
-- =============================================
-- Relational Algebra:
-- τ_{total_appointments DESC} (
--   γ_{full_name; COUNT(a.id)→total_appointments, SUM(completed)→completed, SUM(cancelled)→cancelled, SUM(scheduled)→scheduled} (
--     σ_{role='dentist'}(users) ⟕_{id=dentist_id} appointments
--   )
-- )
SELECT
    u.full_name            AS dentist,
    COUNT(a.id)            AS total_appointments,
    SUM(CASE WHEN a.status = 'completed' THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN a.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
    SUM(CASE WHEN a.status = 'scheduled' THEN 1 ELSE 0 END) AS scheduled
FROM users u
LEFT JOIN appointments a ON u.id = a.dentist_id
WHERE u.role = 'dentist'
GROUP BY u.full_name
ORDER BY total_appointments DESC;

-- =============================================
-- Q3. Total revenue per month
-- =============================================
-- Relational Algebra:
-- τ_{month} (
--   γ_{FORMAT(payment_date,'yyyy-MM')→month; COUNT(id)→payment_count, SUM(amount)→total_revenue} (
--     payments
--   )
-- )
SELECT
    FORMAT(py.payment_date, 'yyyy-MM')  AS month,
    COUNT(py.id)                        AS payment_count,
    SUM(py.amount)                      AS total_revenue
FROM payments py
GROUP BY FORMAT(py.payment_date, 'yyyy-MM')
ORDER BY month;

-- =============================================
-- Q4. Patients who have allergies (subquery)
-- =============================================
-- Relational Algebra:
-- τ_{last_name} (
--   π_{id, first_name, last_name, phone} (
--     patients ⋉_{id=patient_id} σ_{condition_type='allergy'}(medical_history)
--   )
-- )
SELECT p.id, p.first_name, p.last_name, p.phone
FROM patients p
WHERE p.id IN (
    SELECT mh.patient_id
    FROM medical_history mh
    WHERE mh.condition_type = 'allergy'
)
ORDER BY p.last_name;

-- =============================================
-- Q5. Top 10 most expensive treatments ever performed
-- =============================================
-- Relational Algebra:
-- TOP_10 (
--   τ_{cost DESC} (
--     π_{treatment_id, patient, service, cost, status, visit_date} (
--       treatments ⋈_{patient_id=id} patients ⋈_{service_id=id} services ⋈_{visit_id=id} visits
--     )
--   )
-- )
SELECT TOP 10
    t.id            AS treatment_id,
    p.first_name + ' ' + p.last_name AS patient,
    s.name          AS service,
    t.cost,
    t.status,
    v.visit_date
FROM treatments t
INNER JOIN patients p  ON t.patient_id = p.id
INNER JOIN services s  ON t.service_id = s.id
INNER JOIN visits v    ON t.visit_id   = v.id
ORDER BY t.cost DESC;

-- =============================================
-- Q6. Overdue invoices with patient contact info
-- =============================================
-- Relational Algebra:
-- τ_{due_date} (
--   π_{invoice_id, patient, phone, email, total_amount, discount, net_due, due_date, days_overdue} (
--     σ_{status='overdue'}(invoices) ⋈_{patient_id=id} patients
--   )
-- )
SELECT
    i.id            AS invoice_id,
    p.first_name + ' ' + p.last_name AS patient,
    p.phone,
    p.email,
    i.total_amount,
    i.discount,
    (i.total_amount - i.discount) AS net_due,
    i.due_date,
    DATEDIFF(DAY, i.due_date, GETDATE()) AS days_overdue
FROM invoices i
INNER JOIN patients p ON i.patient_id = p.id
WHERE i.status = 'overdue'
ORDER BY i.due_date;

-- =============================================
-- Q7. Dentists who performed both cleanings (service 4) AND root canals (service 9)  [INTERSECT]
-- =============================================
-- Relational Algebra:
-- π_{id, full_name}(users ⋈ visits ⋈ σ_{service_id=4}(treatments))
-- ∩
-- π_{id, full_name}(users ⋈ visits ⋈ σ_{service_id=9}(treatments))
SELECT u.id, u.full_name
FROM users u
INNER JOIN visits v     ON u.id = v.dentist_id
INNER JOIN treatments t ON v.id = t.visit_id
WHERE t.service_id = 4
INTERSECT
SELECT u.id, u.full_name
FROM users u
INNER JOIN visits v     ON u.id = v.dentist_id
INNER JOIN treatments t ON v.id = t.visit_id
WHERE t.service_id = 9;

-- =============================================
-- Q8. Patients who never had a visit (LEFT JOIN)
-- =============================================
-- Relational Algebra:
-- π_{id, patient_name, phone} (
--   σ_{v.id IS NULL} (patients ⟕_{id=patient_id} visits)
-- )
SELECT
    p.id,
    p.first_name + ' ' + p.last_name AS patient_name,
    p.phone
FROM patients p
LEFT JOIN visits v ON p.id = v.patient_id
WHERE v.id IS NULL;

-- =============================================
-- Q9. Average treatment cost by service category
-- =============================================
-- Relational Algebra:
-- τ_{avg_cost DESC} (
--   γ_{category; COUNT(t.id)→treatments_performed, AVG(cost)→avg_cost, MIN(cost)→min_cost, MAX(cost)→max_cost} (
--     treatments ⋈_{service_id=id} services
--   )
-- )
SELECT
    s.category,
    COUNT(t.id)        AS treatments_performed,
    AVG(t.cost)        AS avg_cost,
    MIN(t.cost)        AS min_cost,
    MAX(t.cost)        AS max_cost
FROM treatments t
INNER JOIN services s ON t.service_id = s.id
GROUP BY s.category
ORDER BY avg_cost DESC;

-- =============================================
-- Q10. Payment method distribution
-- =============================================
-- Relational Algebra:
-- τ_{total_amount DESC} (
--   γ_{method; COUNT(*)→count, SUM(amount)→total_amount, COUNT(*)*100.0/|payments|→percentage} (
--     payments
--   )
-- )
SELECT
    py.method,
    COUNT(*)           AS count,
    SUM(py.amount)     AS total_amount,
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM payments) AS DECIMAL(5,2)) AS percentage
FROM payments py
GROUP BY py.method
ORDER BY total_amount DESC;

-- =============================================
-- Q11. Patients with more than 2 visits
-- =============================================
-- Relational Algebra:
-- τ_{visit_count DESC} (
--   σ_{visit_count > 2} (
--     γ_{first_name, last_name; COUNT(v.id)→visit_count} (patients ⋈_{id=patient_id} visits)
--   )
-- )
SELECT
    p.first_name + ' ' + p.last_name AS patient,
    COUNT(v.id) AS visit_count
FROM patients p
INNER JOIN visits v ON p.id = v.patient_id
GROUP BY p.first_name, p.last_name
HAVING COUNT(v.id) > 2
ORDER BY visit_count DESC;

-- =============================================
-- Q12. Services never used in any treatment (NOT EXISTS)
-- =============================================
-- Relational Algebra:
-- τ_{name} (
--   services ▷_{id=service_id} treatments
-- )
-- where ▷ denotes anti-semi-join (equivalent to: services − π_{service_id→id}(treatments))
SELECT s.id, s.name, s.category, s.default_cost
FROM services s
WHERE NOT EXISTS (
    SELECT 1 FROM treatments t WHERE t.service_id = s.id
)
ORDER BY s.name;

-- =============================================
-- Q13. All clinical staff (dentists UNION assistants)
-- =============================================
-- Relational Algebra:
-- τ_{staff_type, full_name} (
--   ρ_{staff_type/'Clinical'}(π_{id,full_name,role}(σ_{role='dentist'}(users)))
--   ∪
--   ρ_{staff_type/'Support'}(π_{id,full_name,role}(σ_{role='assistant'}(users)))
-- )
SELECT id, full_name, role, 'Clinical' AS staff_type
FROM users
WHERE role = 'dentist'
UNION
SELECT id, full_name, role, 'Support' AS staff_type
FROM users
WHERE role = 'assistant'
ORDER BY staff_type, full_name;

-- =============================================
-- Q14. Dentists who have patients but no appointments (EXCEPT)
-- =============================================
-- Relational Algebra:
-- π_{id, full_name}(users ⋈_{id=dentist_id} patients)
-- −
-- π_{id, full_name}(users ⋈_{id=dentist_id} appointments)
SELECT DISTINCT u.id, u.full_name
FROM users u
INNER JOIN patients p ON u.id = p.dentist_id
EXCEPT
SELECT DISTINCT u.id, u.full_name
FROM users u
INNER JOIN appointments a ON u.id = a.dentist_id;

-- =============================================
-- Q15. Patient age breakdown using CASE
-- =============================================
-- Relational Algebra:
-- τ_{age_group} (
--   γ_{age_group; COUNT(*)→patient_count} (
--     π_{CASE(DATEDIFF(YEAR,dob,NOW))→age_group}(patients)
--   )
-- )
SELECT
    CASE
        WHEN DATEDIFF(YEAR, p.date_of_birth, GETDATE()) < 18 THEN 'Under 18'
        WHEN DATEDIFF(YEAR, p.date_of_birth, GETDATE()) BETWEEN 18 AND 35 THEN '18-35'
        WHEN DATEDIFF(YEAR, p.date_of_birth, GETDATE()) BETWEEN 36 AND 55 THEN '36-55'
        ELSE '56+'
    END AS age_group,
    COUNT(*) AS patient_count
FROM patients p
GROUP BY
    CASE
        WHEN DATEDIFF(YEAR, p.date_of_birth, GETDATE()) < 18 THEN 'Under 18'
        WHEN DATEDIFF(YEAR, p.date_of_birth, GETDATE()) BETWEEN 18 AND 35 THEN '18-35'
        WHEN DATEDIFF(YEAR, p.date_of_birth, GETDATE()) BETWEEN 36 AND 55 THEN '36-55'
        ELSE '56+'
    END
ORDER BY age_group;

-- =============================================
-- Q16. Invoices with remaining balance (correlated subquery)
-- =============================================
-- Relational Algebra:
-- τ_{balance DESC} (
--   σ_{balance > 0} (
--     π_{invoice_id, patient, total_amount, discount, net_due, total_paid, balance} (
--       invoices ⋈_{patient_id=id} patients
--       ⟕_{invoice_id} γ_{invoice_id; SUM(amount)→total_paid}(payments)
--     )
--   )
-- )
SELECT
    i.id                AS invoice_id,
    p.first_name + ' ' + p.last_name AS patient,
    i.total_amount,
    i.discount,
    (i.total_amount - i.discount) AS net_due,
    ISNULL((SELECT SUM(py.amount) FROM payments py WHERE py.invoice_id = i.id), 0) AS total_paid,
    (i.total_amount - i.discount) - ISNULL((SELECT SUM(py.amount) FROM payments py WHERE py.invoice_id = i.id), 0) AS balance
FROM invoices i
INNER JOIN patients p ON i.patient_id = p.id
WHERE (i.total_amount - i.discount) - ISNULL((SELECT SUM(py.amount) FROM payments py WHERE py.invoice_id = i.id), 0) > 0
ORDER BY balance DESC;

-- =============================================
-- Q17. Appointments within a date range (BETWEEN)
-- =============================================
-- Relational Algebra:
-- τ_{start_time} (
--   π_{id, patient, dentist, service, start_time, status} (
--     σ_{start_time >= '2024-01-15' ∧ start_time <= '2024-01-31'} (
--       appointments ⋈ patients ⋈ users ⟕ services
--     )
--   )
-- )
SELECT
    a.id,
    p.first_name + ' ' + p.last_name AS patient,
    u.full_name AS dentist,
    s.name      AS service,
    a.start_time,
    a.status
FROM appointments a
INNER JOIN patients p ON a.patient_id = p.id
INNER JOIN users u    ON a.dentist_id = u.id
LEFT  JOIN services s ON a.service_id = s.id
WHERE a.start_time BETWEEN '2024-01-15' AND '2024-01-31'
ORDER BY a.start_time;

-- =============================================
-- Q18. Search patients by name pattern (LIKE)
-- =============================================
-- Relational Algebra:
-- τ_{last_name} (
--   σ_{first_name LIKE 'A%' ∨ last_name LIKE '%yan'} (
--     π_{id, first_name, last_name, phone, email}(patients)
--   )
-- )
SELECT id, first_name, last_name, phone, email
FROM patients
WHERE first_name LIKE 'A%' OR last_name LIKE '%yan'
ORDER BY last_name;

-- =============================================
-- Q19. Distinct services actually used in treatments
-- =============================================
-- Relational Algebra:
-- τ_{category, name} (
--   δ(π_{id, name, category}(services ⋉_{id=service_id} treatments))
-- )
-- where δ denotes duplicate elimination (DISTINCT)
SELECT DISTINCT s.id, s.name, s.category
FROM services s
INNER JOIN treatments t ON s.id = t.service_id
ORDER BY s.category, s.name;

-- =============================================
-- Q20. RIGHT JOIN — all users and their patient count (including users with 0 patients)
-- =============================================
-- Relational Algebra:
-- τ_{patient_count DESC} (
--   γ_{id, full_name, role; COUNT(p.id)→patient_count} (
--     patients ⟖_{dentist_id=id} users
--   )
-- )
-- where ⟖ denotes RIGHT OUTER JOIN
SELECT
    u.id,
    u.full_name,
    u.role,
    COUNT(p.id) AS patient_count
FROM patients p
RIGHT JOIN users u ON p.dentist_id = u.id
GROUP BY u.id, u.full_name, u.role
ORDER BY patient_count DESC;

-- =============================================
-- Q21. CROSS JOIN — Dentist-service combinations never performed
-- =============================================
-- Relational Algebra:
-- τ_{full_name, category, name} (
--   π_{dentist, service_name, category} (
--     (σ_{role='dentist'}(users) × services)
--     − π_{dentist_id, service_id}(visits ⋈ treatments)
--   )
-- )
-- where × denotes Cartesian product (CROSS JOIN)
SELECT
    u.full_name     AS dentist,
    s.name          AS service_name,
    s.category
FROM users u
CROSS JOIN services s
WHERE u.role = 'dentist'
  AND NOT EXISTS (
      SELECT 1
      FROM visits v
      INNER JOIN treatments t ON v.id = t.visit_id
      WHERE v.dentist_id = u.id AND t.service_id = s.id
  )
ORDER BY u.full_name, s.category, s.name;

-- =============================================
-- Q22. Window functions — Rank each patient's visits chronologically (ROW_NUMBER, RANK)
-- =============================================
-- Relational Algebra (extended with window operator ω):
-- τ_{patient, visit_date} (
--   π_{patient, dentist, visit_date, chief_complaint, visit_number, overall_rank} (
--     ω_{ROW_NUMBER() PARTITION BY patient_id ORDER BY visit_date → visit_number,
--        RANK() ORDER BY visit_date → overall_rank} (
--       visits ⋈ patients ⋈ users
--     )
--   )
-- )
-- Note: ω (omega) is the extended RA window function operator
SELECT
    p.first_name + ' ' + p.last_name AS patient,
    u.full_name                      AS dentist,
    v.visit_date,
    v.chief_complaint,
    ROW_NUMBER() OVER (PARTITION BY v.patient_id ORDER BY v.visit_date) AS visit_number,
    RANK()       OVER (ORDER BY v.visit_date)                           AS overall_rank
FROM visits v
INNER JOIN patients p ON v.patient_id = p.id
INNER JOIN users u    ON v.dentist_id = u.id
ORDER BY patient, visit_date;

-- =============================================
-- Q23. CTE — Patients whose total spending exceeds the clinic average
-- =============================================
-- Relational Algebra:
-- Let R1 = γ_{patient_id; SUM(cost)→total_cost}(treatments)
-- Let R2 = γ_{; AVG(total_cost)→avg_cost}(R1)
-- τ_{total_cost DESC} (
--   π_{patient, total_cost, clinic_average, above_average_by} (
--     σ_{total_cost > avg_cost}(R1 × R2) ⋈_{patient_id=id} patients
--   )
-- )
WITH PatientSpend AS (
    SELECT
        t.patient_id,
        SUM(t.cost) AS total_cost
    FROM treatments t
    GROUP BY t.patient_id
),
AvgSpend AS (
    SELECT AVG(total_cost) AS avg_cost FROM PatientSpend
)
SELECT
    p.first_name + ' ' + p.last_name AS patient,
    ps.total_cost,
    av.avg_cost AS clinic_average,
    ps.total_cost - av.avg_cost AS above_average_by
FROM PatientSpend ps
CROSS JOIN AvgSpend av
INNER JOIN patients p ON ps.patient_id = p.id
WHERE ps.total_cost > av.avg_cost
ORDER BY ps.total_cost DESC;

-- =============================================
-- Q24. FULL OUTER JOIN — Services with treatment usage statistics
-- =============================================
-- Relational Algebra:
-- τ_{times_used DESC} (
--   γ_{s.id, name, category, default_cost; COUNT(t.id)→times_used, SUM(cost)→total_revenue} (
--     services ⟗_{id=service_id} treatments
--   )
-- )
-- where ⟗ denotes FULL OUTER JOIN
SELECT
    s.id           AS service_id,
    s.name         AS service_name,
    s.category,
    s.default_cost,
    COUNT(t.id)    AS times_used,
    ISNULL(SUM(t.cost), 0) AS total_revenue
FROM services s
FULL OUTER JOIN treatments t ON s.id = t.service_id
GROUP BY s.id, s.name, s.category, s.default_cost
ORDER BY times_used DESC;

-- =============================================
-- Q25. LAG / LEAD — Compare each payment with the patient's previous and next payment
-- =============================================
-- Relational Algebra (extended with window operator ω):
-- τ_{patient, payment_date} (
--   ω_{LAG(amount,1) PARTITION BY patient_id ORDER BY payment_date → prev_payment,
--      LEAD(amount,1) PARTITION BY patient_id ORDER BY payment_date → next_payment} (
--     payments ⋈_{patient_id=id} patients
--   )
-- )
-- Note: LAG/LEAD require extended RA with window operator ω
SELECT
    p.first_name + ' ' + p.last_name AS patient,
    py.payment_date,
    py.amount,
    py.method,
    LAG(py.amount,  1) OVER (PARTITION BY py.patient_id ORDER BY py.payment_date) AS prev_payment,
    LEAD(py.amount, 1) OVER (PARTITION BY py.patient_id ORDER BY py.payment_date) AS next_payment,
    py.amount - ISNULL(LAG(py.amount, 1) OVER (PARTITION BY py.patient_id ORDER BY py.payment_date), 0) AS change_from_prev
FROM payments py
INNER JOIN patients p ON py.patient_id = p.id
ORDER BY patient, py.payment_date;

-- =============================================
-- Q26. Self JOIN — Patient pairs sharing the same dentist and birth year
-- =============================================
-- Relational Algebra:
-- τ_{shared_dentist, birth_year} (
--   π_{patient_1, patient_2, shared_dentist, birth_year} (
--     σ_{p1.id < p2.id ∧ p1.dentist_id = p2.dentist_id ∧ YEAR(p1.dob) = YEAR(p2.dob)} (
--       ρ_{p1}(patients) × ρ_{p2}(patients)
--     ) ⋈_{p1.dentist_id=id} users
--   )
-- )
SELECT
    p1.first_name + ' ' + p1.last_name AS patient_1,
    p2.first_name + ' ' + p2.last_name AS patient_2,
    u.full_name AS shared_dentist,
    YEAR(p1.date_of_birth) AS birth_year
FROM patients p1
INNER JOIN patients p2 ON p1.dentist_id = p2.dentist_id
                      AND YEAR(p1.date_of_birth) = YEAR(p2.date_of_birth)
                      AND p1.id < p2.id
INNER JOIN users u ON p1.dentist_id = u.id
ORDER BY shared_dentist, birth_year;


-- =============================================================================
-- =============================================================================
--                             VIEWS
-- =============================================================================
-- =============================================================================

-- =============================================
-- V1. Patient Overview — patient + dentist + medical alerts
-- =============================================
GO
CREATE VIEW vw_PatientOverview AS
SELECT
    p.id            AS patient_id,
    p.first_name + ' ' + p.last_name AS patient_name,
    p.phone,
    p.email,
    p.date_of_birth,
    p.gender,
    u.full_name     AS dentist_name,
    (SELECT COUNT(*) FROM medical_history mh WHERE mh.patient_id = p.id) AS medical_alert_count,
    (SELECT COUNT(*) FROM visits v WHERE v.patient_id = p.id)            AS total_visits,
    p.created_at    AS registered_on
FROM patients p
INNER JOIN users u ON p.dentist_id = u.id;
GO

-- =============================================
-- V2. Appointment Details — full appointment info with names
-- =============================================
CREATE VIEW vw_AppointmentDetails AS
SELECT
    a.id            AS appointment_id,
    p.first_name + ' ' + p.last_name AS patient_name,
    u.full_name     AS dentist_name,
    s.name          AS service_name,
    a.title,
    a.start_time,
    a.end_time,
    a.status,
    a.notes
FROM appointments a
INNER JOIN patients p ON a.patient_id = p.id
INNER JOIN users u    ON a.dentist_id = u.id
LEFT  JOIN services s ON a.service_id = s.id;
GO

-- =============================================
-- V3. Revenue by Dentist
-- =============================================
CREATE VIEW vw_RevenueByDentist AS
SELECT
    u.id            AS dentist_id,
    u.full_name     AS dentist_name,
    COUNT(DISTINCT i.id) AS invoice_count,
    SUM(i.total_amount)  AS total_billed,
    SUM(i.discount)      AS total_discounts,
    ISNULL(SUM(py_totals.paid), 0) AS total_collected
FROM users u
INNER JOIN visits v   ON u.id = v.dentist_id
INNER JOIN invoices i ON v.id = i.visit_id
LEFT JOIN (
    SELECT invoice_id, SUM(amount) AS paid
    FROM payments
    GROUP BY invoice_id
) py_totals ON i.id = py_totals.invoice_id
WHERE u.role = 'dentist'
GROUP BY u.id, u.full_name;
GO

-- =============================================
-- V4. Overdue Invoices
-- =============================================
CREATE VIEW vw_OverdueInvoices AS
SELECT
    i.id            AS invoice_id,
    p.first_name + ' ' + p.last_name AS patient_name,
    p.phone,
    i.total_amount,
    i.discount,
    (i.total_amount - i.discount) AS net_due,
    i.due_date,
    DATEDIFF(DAY, i.due_date, GETDATE()) AS days_overdue
FROM invoices i
INNER JOIN patients p ON i.patient_id = p.id
WHERE i.status = 'overdue';
GO

-- =============================================
-- V5. Treatment History — treatments with visit, patient, service, tooth details
-- =============================================
CREATE VIEW vw_TreatmentHistory AS
SELECT
    t.id            AS treatment_id,
    p.first_name + ' ' + p.last_name AS patient_name,
    u.full_name     AS dentist_name,
    s.name          AS service_name,
    s.category      AS service_category,
    t.cost,
    t.status,
    t.notes,
    v.visit_date,
    v.diagnosis,
    STRING_AGG(CAST(tt.tooth_number AS NVARCHAR), ', ') AS teeth_treated
FROM treatments t
INNER JOIN visits v     ON t.visit_id   = v.id
INNER JOIN patients p   ON t.patient_id = p.id
INNER JOIN users u      ON v.dentist_id = u.id
INNER JOIN services s   ON t.service_id = s.id
LEFT  JOIN treatment_teeth tt ON t.id   = tt.treatment_id
GROUP BY t.id, p.first_name, p.last_name, u.full_name, s.name, s.category,
         t.cost, t.status, t.notes, v.visit_date, v.diagnosis;
GO

-- =============================================
-- V6. Monthly Revenue Summary
-- =============================================
CREATE VIEW vw_MonthlyRevenue AS
SELECT
    FORMAT(py.payment_date, 'yyyy-MM') AS month,
    COUNT(py.id)       AS payment_count,
    SUM(py.amount)     AS total_revenue,
    AVG(py.amount)     AS avg_payment,
    MIN(py.amount)     AS min_payment,
    MAX(py.amount)     AS max_payment
FROM payments py
GROUP BY FORMAT(py.payment_date, 'yyyy-MM');
GO


-- =============================================================================
-- =============================================================================
--                            TRIGGERS
-- =============================================================================
-- =============================================================================

-- =============================================
-- T1. Auto-update invoice status to 'paid' when payments cover the net amount
-- =============================================
CREATE TRIGGER trg_UpdateInvoiceStatus
ON payments
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE i
    SET i.status = 'paid'
    FROM invoices i
    INNER JOIN inserted ins ON i.id = ins.invoice_id
    WHERE i.status <> 'paid'
      AND (i.total_amount - i.discount) <= (
          SELECT ISNULL(SUM(py.amount), 0)
          FROM payments py
          WHERE py.invoice_id = i.id
      );
END;
GO

-- =============================================
-- T2. Prevent booking appointments in the past
-- =============================================
CREATE TRIGGER trg_PreventPastAppointment
ON appointments
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE start_time < GETDATE())
    BEGIN
        RAISERROR('Cannot book an appointment in the past.', 16, 1);
        RETURN;
    END

    INSERT INTO appointments (dentist_id, patient_id, service_id, title, start_time, end_time, status, notes)
    SELECT dentist_id, patient_id, service_id, title, start_time, end_time, status, notes
    FROM inserted;
END;
GO

-- =============================================
-- T3. Audit log for patient deletions
-- =============================================
CREATE TABLE patient_audit_log (
    id           INT           IDENTITY(1,1) PRIMARY KEY,
    patient_id   INT           NOT NULL,
    first_name   NVARCHAR(100),
    last_name    NVARCHAR(100),
    deleted_by   NVARCHAR(128) DEFAULT SUSER_SNAME(),
    deleted_at   DATETIME2     DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_LogPatientDeletion
ON patients
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO patient_audit_log (patient_id, first_name, last_name)
    SELECT id, first_name, last_name
    FROM deleted;
END;
GO

-- =============================================
-- T4. Auto-set due_date to issued_date + 14 days if NULL
-- =============================================
CREATE TRIGGER trg_AutoSetDueDate
ON invoices
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE i
    SET i.due_date = DATEADD(DAY, 14, i.issued_date)
    FROM invoices i
    INNER JOIN inserted ins ON i.id = ins.id
    WHERE i.due_date IS NULL;
END;
GO


-- =============================================================================
-- =============================================================================
--                        STORED PROCEDURES
-- =============================================================================
-- =============================================================================

-- =============================================
-- SP1. Book an appointment with validation
-- =============================================
CREATE PROCEDURE sp_BookAppointment
    @dentist_id  INT,
    @patient_id  INT,
    @service_id  INT,
    @title       NVARCHAR(255),
    @start_time  DATETIME2,
    @end_time    DATETIME2,
    @notes       NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Validate dentist exists and is a dentist
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = @dentist_id AND role = 'dentist')
    BEGIN
        RAISERROR('Invalid dentist ID or user is not a dentist.', 16, 1);
        RETURN;
    END

    -- Validate patient exists
    IF NOT EXISTS (SELECT 1 FROM patients WHERE id = @patient_id)
    BEGIN
        RAISERROR('Patient not found.', 16, 1);
        RETURN;
    END

    -- Validate no overlapping appointment for the same dentist
    IF EXISTS (
        SELECT 1 FROM appointments
        WHERE dentist_id = @dentist_id
          AND status NOT IN ('cancelled')
          AND @start_time < end_time
          AND @end_time   > start_time
    )
    BEGIN
        RAISERROR('Dentist has an overlapping appointment at that time.', 16, 1);
        RETURN;
    END

    INSERT INTO appointments (dentist_id, patient_id, service_id, title, start_time, end_time, status, notes)
    VALUES (@dentist_id, @patient_id, @service_id, @title, @start_time, @end_time, 'scheduled', @notes);

    SELECT SCOPE_IDENTITY() AS new_appointment_id;
END;
GO

-- =============================================
-- SP2. Generate invoice from a visit by summing its treatments
-- =============================================
CREATE PROCEDURE sp_GenerateInvoice
    @visit_id  INT,
    @discount  DECIMAL(10,2) = 0
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @patient_id INT;
    DECLARE @total      DECIMAL(10,2);

    -- Get patient from visit
    SELECT @patient_id = patient_id FROM visits WHERE id = @visit_id;
    IF @patient_id IS NULL
    BEGIN
        RAISERROR('Visit not found.', 16, 1);
        RETURN;
    END

    -- Check no invoice already exists for this visit
    IF EXISTS (SELECT 1 FROM invoices WHERE visit_id = @visit_id)
    BEGIN
        RAISERROR('An invoice already exists for this visit.', 16, 1);
        RETURN;
    END

    -- Sum treatment costs
    SELECT @total = ISNULL(SUM(cost), 0) FROM treatments WHERE visit_id = @visit_id;
    IF @total = 0
    BEGIN
        RAISERROR('No treatments found for this visit.', 16, 1);
        RETURN;
    END

    INSERT INTO invoices (visit_id, patient_id, total_amount, discount, status)
    VALUES (@visit_id, @patient_id, @total, @discount, 'issued');

    SELECT SCOPE_IDENTITY() AS new_invoice_id, @total AS total_amount, @discount AS discount;
END;
GO

-- =============================================
-- SP3. Get patient summary
-- =============================================
CREATE PROCEDURE sp_GetPatientSummary
    @patient_id INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Patient info
    SELECT
        p.id,
        p.first_name + ' ' + p.last_name AS full_name,
        p.phone,
        p.email,
        p.date_of_birth,
        p.gender,
        u.full_name AS dentist_name,
        p.created_at AS registered_on
    FROM patients p
    INNER JOIN users u ON p.dentist_id = u.id
    WHERE p.id = @patient_id;

    -- Visit stats
    SELECT
        COUNT(v.id)            AS total_visits,
        MIN(v.visit_date)      AS first_visit,
        MAX(v.visit_date)      AS last_visit
    FROM visits v
    WHERE v.patient_id = @patient_id;

    -- Financial summary
    SELECT
        ISNULL(SUM(i.total_amount - i.discount), 0) AS total_billed,
        ISNULL(SUM(py_totals.paid), 0)               AS total_paid,
        ISNULL(SUM(i.total_amount - i.discount), 0) - ISNULL(SUM(py_totals.paid), 0) AS balance
    FROM invoices i
    LEFT JOIN (
        SELECT invoice_id, SUM(amount) AS paid
        FROM payments
        GROUP BY invoice_id
    ) py_totals ON i.id = py_totals.invoice_id
    WHERE i.patient_id = @patient_id;

    -- Medical alerts
    SELECT condition_type, description, recorded_at
    FROM medical_history
    WHERE patient_id = @patient_id
    ORDER BY recorded_at DESC;
END;
GO

-- =============================================
-- SP4. Monthly report — revenue, appointments, new patients
-- =============================================
CREATE PROCEDURE sp_MonthlyReport
    @year  INT,
    @month INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @start_date DATE = DATEFROMPARTS(@year, @month, 1);
    DECLARE @end_date   DATE = DATEADD(MONTH, 1, @start_date);

    -- Revenue
    SELECT
        SUM(amount) AS total_revenue,
        COUNT(*)    AS payment_count
    FROM payments
    WHERE payment_date >= @start_date AND payment_date < @end_date;

    -- Appointments
    SELECT
        COUNT(*)                                                  AS total_appointments,
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END)    AS completed,
        SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END)    AS cancelled,
        SUM(CASE WHEN status = 'no_show'   THEN 1 ELSE 0 END)    AS no_show
    FROM appointments
    WHERE start_time >= @start_date AND start_time < @end_date;

    -- New patients registered this month
    SELECT COUNT(*) AS new_patients
    FROM patients
    WHERE created_at >= @start_date AND created_at < @end_date;
END;
GO

-- =============================================
-- SP5. Cancel an appointment
-- =============================================
CREATE PROCEDURE sp_CancelAppointment
    @appointment_id INT,
    @reason         NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @current_status NVARCHAR(20);

    SELECT @current_status = status FROM appointments WHERE id = @appointment_id;

    IF @current_status IS NULL
    BEGIN
        RAISERROR('Appointment not found.', 16, 1);
        RETURN;
    END

    IF @current_status IN ('completed', 'cancelled')
    BEGIN
        RAISERROR('Cannot cancel an appointment that is already completed or cancelled.', 16, 1);
        RETURN;
    END

    UPDATE appointments
    SET status = 'cancelled',
        notes  = CASE
                     WHEN notes IS NULL THEN @reason
                     WHEN @reason IS NOT NULL THEN notes + ' | Cancellation: ' + @reason
                     ELSE notes
                 END
    WHERE id = @appointment_id;

    SELECT @appointment_id AS cancelled_appointment_id, 'cancelled' AS new_status;
END;
GO


-- =============================================================================
-- =============================================================================
--                      DCL — ACCESS CONTROL
-- =============================================================================
-- =============================================================================

-- =============================================
-- Create logins (server-level)
-- =============================================
CREATE LOGIN dental_admin        WITH PASSWORD = 'Admin@Dental2024!';
CREATE LOGIN dental_doctor       WITH PASSWORD = 'Doctor@Dental2024!';
CREATE LOGIN dental_receptionist WITH PASSWORD = 'Recept@Dental2024!';
GO

-- =============================================
-- Create database users (database-level)
-- =============================================
USE doq_db;
GO

CREATE USER db_admin          FOR LOGIN dental_admin;
CREATE USER dentist_user      FOR LOGIN dental_doctor;
CREATE USER receptionist_user FOR LOGIN dental_receptionist;
GO

-- =============================================
-- Role 1: db_admin — full control
-- =============================================
ALTER ROLE db_owner ADD MEMBER db_admin;
GO

-- =============================================
-- Role 2: dentist_user — clinical access
-- =============================================
GRANT SELECT, INSERT, UPDATE    ON patients         TO dentist_user;
GRANT SELECT, INSERT, UPDATE    ON medical_history   TO dentist_user;
GRANT SELECT, INSERT, UPDATE    ON visits            TO dentist_user;
GRANT SELECT, INSERT, UPDATE    ON treatments        TO dentist_user;
GRANT SELECT, INSERT, UPDATE    ON treatment_teeth   TO dentist_user;
GRANT SELECT                    ON services          TO dentist_user;
GRANT SELECT                    ON appointments      TO dentist_user;
GRANT SELECT                    ON invoices          TO dentist_user;
GRANT SELECT                    ON vw_PatientOverview    TO dentist_user;
GRANT SELECT                    ON vw_TreatmentHistory   TO dentist_user;
GRANT EXECUTE                   ON sp_GetPatientSummary  TO dentist_user;

DENY DELETE ON patients       TO dentist_user;
DENY DELETE ON medical_history TO dentist_user;
DENY DELETE ON visits         TO dentist_user;
DENY DELETE ON treatments     TO dentist_user;
GO

-- =============================================
-- Role 3: receptionist_user — scheduling & billing
-- =============================================
GRANT SELECT, INSERT, UPDATE    ON appointments  TO receptionist_user;
GRANT SELECT, INSERT, UPDATE    ON invoices      TO receptionist_user;
GRANT SELECT, INSERT, UPDATE    ON payments      TO receptionist_user;
GRANT SELECT                    ON patients      TO receptionist_user;
GRANT SELECT                    ON services      TO receptionist_user;
GRANT SELECT                    ON users         TO receptionist_user;
GRANT SELECT                    ON vw_AppointmentDetails TO receptionist_user;
GRANT SELECT                    ON vw_OverdueInvoices    TO receptionist_user;
GRANT SELECT                    ON vw_MonthlyRevenue     TO receptionist_user;
GRANT EXECUTE                   ON sp_BookAppointment    TO receptionist_user;
GRANT EXECUTE                   ON sp_CancelAppointment  TO receptionist_user;
GRANT EXECUTE                   ON sp_GenerateInvoice    TO receptionist_user;

DENY DELETE ON appointments TO receptionist_user;
DENY DELETE ON invoices     TO receptionist_user;
DENY DELETE ON payments     TO receptionist_user;
DENY UPDATE ON patients     TO receptionist_user;
GO

-- =============================================
-- Revoke examples (demonstrating DCL)
-- =============================================
REVOKE UPDATE ON invoices FROM receptionist_user;
GO

GRANT UPDATE ON invoices TO receptionist_user;
GO
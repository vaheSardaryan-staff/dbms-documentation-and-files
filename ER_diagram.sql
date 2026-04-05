CREATE TABLE [users] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [full_name] text NOT NULL,
  [email] text UNIQUE NOT NULL,
  [role] text NOT NULL,
  [created_at] timestamp DEFAULT (now())
)
GO

CREATE TABLE [profiles] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [user_id] int UNIQUE NOT NULL,
  [phone] text,
  [avatar_url] text,
  [subscription_plan] text
)
GO

CREATE TABLE [patients] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [dentist_id] int NOT NULL,
  [first_name] text NOT NULL,
  [last_name] text NOT NULL,
  [phone] text,
  [email] text,
  [date_of_birth] date,
  [gender] text,
  [notes] text,
  [created_at] timestamp DEFAULT (now())
)
GO

CREATE TABLE [medical_history] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [patient_id] int NOT NULL,
  [condition_type] text NOT NULL,
  [description] text NOT NULL,
  [recorded_at] timestamp DEFAULT (now())
)
GO

CREATE TABLE [services] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [name] text NOT NULL,
  [category] text,
  [default_cost] numeric NOT NULL,
  [duration_minutes] int,
  [description] text
)
GO

CREATE TABLE [appointments] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [dentist_id] int NOT NULL,
  [patient_id] int NOT NULL,
  [service_id] int,
  [title] text,
  [start_time] timestamp NOT NULL,
  [end_time] timestamp NOT NULL,
  [status] text NOT NULL,
  [notes] text
)
GO

CREATE TABLE [visits] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [patient_id] int NOT NULL,
  [dentist_id] int NOT NULL,
  [appointment_id] int,
  [visit_date] timestamp NOT NULL,
  [chief_complaint] text,
  [diagnosis] text,
  [status] text NOT NULL
)
GO

CREATE TABLE [treatments] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [visit_id] int NOT NULL,
  [patient_id] int NOT NULL,
  [service_id] int NOT NULL,
  [cost] numeric NOT NULL,
  [status] text NOT NULL,
  [notes] text
)
GO

CREATE TABLE [treatment_teeth] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [treatment_id] int NOT NULL,
  [tooth_number] int NOT NULL,
  [surface] text
)
GO

CREATE TABLE [invoices] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [visit_id] int NOT NULL,
  [patient_id] int NOT NULL,
  [issued_date] timestamp DEFAULT (now()),
  [due_date] timestamp,
  [total_amount] numeric NOT NULL,
  [discount] numeric DEFAULT (0),
  [status] text NOT NULL
)
GO

CREATE TABLE [payments] (
  [id] int PRIMARY KEY IDENTITY(1, 1),
  [invoice_id] int NOT NULL,
  [patient_id] int NOT NULL,
  [amount] numeric NOT NULL,
  [method] text NOT NULL,
  [payment_date] timestamp DEFAULT (now()),
  [notes] text
)
GO

ALTER TABLE [profiles] ADD FOREIGN KEY ([user_id]) REFERENCES [users] ([id])
GO

ALTER TABLE [patients] ADD FOREIGN KEY ([dentist_id]) REFERENCES [users] ([id])
GO

ALTER TABLE [medical_history] ADD FOREIGN KEY ([patient_id]) REFERENCES [patients] ([id])
GO

ALTER TABLE [appointments] ADD FOREIGN KEY ([patient_id]) REFERENCES [patients] ([id])
GO

ALTER TABLE [appointments] ADD FOREIGN KEY ([dentist_id]) REFERENCES [users] ([id])
GO

ALTER TABLE [appointments] ADD FOREIGN KEY ([service_id]) REFERENCES [services] ([id])
GO

ALTER TABLE [visits] ADD FOREIGN KEY ([patient_id]) REFERENCES [patients] ([id])
GO

ALTER TABLE [visits] ADD FOREIGN KEY ([dentist_id]) REFERENCES [users] ([id])
GO

ALTER TABLE [visits] ADD FOREIGN KEY ([appointment_id]) REFERENCES [appointments] ([id])
GO

ALTER TABLE [treatments] ADD FOREIGN KEY ([visit_id]) REFERENCES [visits] ([id])
GO

ALTER TABLE [treatments] ADD FOREIGN KEY ([patient_id]) REFERENCES [patients] ([id])
GO

ALTER TABLE [treatments] ADD FOREIGN KEY ([service_id]) REFERENCES [services] ([id])
GO

ALTER TABLE [treatment_teeth] ADD FOREIGN KEY ([treatment_id]) REFERENCES [treatments] ([id])
GO

ALTER TABLE [invoices] ADD FOREIGN KEY ([visit_id]) REFERENCES [visits] ([id])
GO

ALTER TABLE [invoices] ADD FOREIGN KEY ([patient_id]) REFERENCES [patients] ([id])
GO

ALTER TABLE [payments] ADD FOREIGN KEY ([invoice_id]) REFERENCES [invoices] ([id])
GO

ALTER TABLE [payments] ADD FOREIGN KEY ([patient_id]) REFERENCES [patients] ([id])
GO

ALTER TABLE [payments] ADD FOREIGN KEY ([invoice_id]) REFERENCES [payments] ([id])
GO

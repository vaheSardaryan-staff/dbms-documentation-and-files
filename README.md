# Dental Clinic Database Management System

A complete database design project for a dental clinic management system (doq_db), built with **SQL Server**. This repository contains the full database schema, sample data, and UML diagrams documenting the system architecture and workflows.

## Project Structure

| File | Description |
|------|-------------|
| `sql_server.sql` | Full SQL Server script — DDL (schema creation), constraints, indexes, and DML (40+ sample rows per table) |
| `ER_diagram.sql` | Entity-Relationship diagram definition exported from [dbdiagram.io](https://dbdiagram.io) |
| `ER_diagram.pdf` | Visual ER diagram showing all tables, columns, and relationships |
| `use_case_diagram.html` | UML Use-Case diagram — actors (Admin, Receptionist, Dentist, Patient) and their interactions |
| `activity_diagram.html` | UML Activity diagram — patient workflow from arrival to payment, with swimlanes |

## Database Schema

The database (`doq_db`) consists of **11 tables** organized into the following modules:

### User Management
- **users** — clinic staff (dentists, assistants, admins) with role-based access
- **profiles** — extended user info (phone, avatar, subscription plan)

### Patient Management
- **patients** — patient demographics, linked to their assigned dentist
- **medical_history** — allergies, chronic diseases, medications, prior surgeries

### Service Catalog
- **services** — dental procedures with categories (restorative, preventive, orthodontic, surgical, cosmetic, diagnostic), default cost, and duration

### Scheduling
- **appointments** — scheduled visits linking a dentist, patient, and optional service

### Clinical Records
- **visits** — actual clinic visits with diagnosis and chief complaint
- **treatments** — procedures performed during a visit, with cost and status
- **treatment_teeth** — specific teeth and surfaces treated (tooth numbers 1-32)

### Billing
- **invoices** — generated per visit, with totals, discounts, and status tracking
- **payments** — individual payments against invoices (cash, card, transfer, insurance)

## ER Diagram

The ER diagram (`ER_diagram.pdf`) illustrates the full relational model with primary keys, foreign keys, and cardinality notations.

## UML Diagrams

### Use-Case Diagram
Open `use_case_diagram.html` in a browser to view the use-case diagram. It defines four actors:
- **Admin** — manage users/roles, service catalog, access control, system reports
- **Receptionist** — register patients, schedule/cancel appointments, generate invoices, process payments
- **Dentist** — view patients and schedules, record visits/diagnoses, perform treatments, view medical history
- **Patient** — request appointments, view treatment history, make payments, update personal info

### Activity Diagram
Open `activity_diagram.html` in a browser to view the activity diagram. It models the full patient workflow with three swimlanes (Reception, Dentist, Billing) covering:
1. Patient arrival and registration
2. Check-in and appointment verification
3. Examination, diagnosis, and treatment
4. Invoice generation and payment processing

## Tech Stack

- **Database**: Microsoft SQL Server
- **Schema Design**: [dbdiagram.io](https://dbdiagram.io)
- **Diagrams**: HTML/SVG (self-contained, no dependencies)

## Getting Started

1. Open `sql_server.sql` in SQL Server Management Studio (SSMS) or Azure Data Studio
2. Execute the script to create the `doq_db` database, all tables, indexes, and sample data
3. Open the `.html` files in any browser to view the UML diagrams

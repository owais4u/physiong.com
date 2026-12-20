# PhysioNG CRM demo data

This folder contains spreadsheet-ready sample data for CRM relationship management across clinics, hospitals, doctors and patient contacts.

## Files

- `demo-data/PhysioNG_CRM_Demo_Data.xlsx` is a workbook with four tabs: Patients, Clinics, Doctors and Hospitals.
- `demo-data/patients.csv`, `clinics.csv`, `doctors.csv` and `hospitals.csv` are individual CSV imports.

To use Google Sheets, upload the XLSX file to Google Drive and choose **Open with Google Sheets**, or create a blank Google Sheet and import each CSV as a separate tab. No Google Drive connection is configured in this workspace, so the files are prepared for import instead of being uploaded directly.

## Demo data notes

All people, contact details and organizations in these files are fictional examples. Email addresses use the reserved `.example` domain. The patient tab contains CRM contact and follow-up fields only, with no diagnoses, treatment notes or other clinical information.

IDs link records across tabs. Patient rows reference clinic, doctor and hospital IDs. Doctor rows reference clinic and hospital IDs.

The sample statuses and dates illustrate CRM workflows. They are not live appointments or real customer records.

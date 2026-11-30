# LAWCCHECK Backend Testing Guide

## 1. Overview

This document describes the testing procedures for the LAWCCHECK Django REST API.

The main objectives are:

- Verify API functionality.
- Test JWT authentication and authorization.
- Verify lawyer-specific data isolation.
- Test CRUD operations for all major resources.
- Ensure users cannot access or modify another lawyer's records.

### Backend Environment

- Framework: Django REST Framework
- Authentication: JWT (SimpleJWT)
- Database: PostgreSQL (configured through environment variables)
- API documentation: `docs/API_DOCUMENTATION.md`
- Local development URL: `http://127.0.0.1:8000`

## 2. Test Accounts

Two additional lawyer accounts were used during previous backend testing.

| Account label | Purpose |
|---|---|
| Second Lawyer | Test access and data isolation between two lawyers |
| Test Lawyer | Test API functionality and authorization |

### Account Credentials

- Second Lawyer credentials are maintained separately in `sec_lawyer.txt`.
- Test Lawyer credentials are maintained separately in `test_lawyer.txt`.

**Security rules:**

- Never add passwords or authentication tokens to this document.
- Never commit credential files to GitHub.
- Use separate JWT access tokens for each lawyer.
- Do not use real client or confidential legal information during testing.

## 3. Starting the Backend

Open PowerShell and run:

```powershell
cd E:\MyProjects\lawccheck-backend\backend
.\.venv\Scripts\Activate.ps1
python manage.py runserver
```

The development API should be available at:

```text
http://127.0.0.1:8000/
```

Keep the terminal running while performing API tests.

### Authentication

The API uses JWT authentication.

Login endpoint:

```text
POST /api/auth/login/
```

Include the access token in authenticated requests:

```text
Authorization: Bearer YOUR_ACCESS_TOKEN
```

Each lawyer must use their own access token when testing data isolation.

## 4. Obtaining JWT Tokens for Test Accounts

Each lawyer must authenticate separately to obtain their own access token.

### 4.1 Login as the Second Lawyer

Run the following in PowerShell:

```powershell
$secondPhone = Read-Host "Enter second lawyer phone number"
$secondPassword = [System.Net.NetworkCredential]::new(
    "",
    (Read-Host "Enter second lawyer password" -AsSecureString)
).Password

$secondLoginBody = @{
    phone_number = $secondPhone
    password = $secondPassword
} | ConvertTo-Json

$secondLogin = Invoke-RestMethod `
    -Uri "http://127.0.0.1:8000/api/auth/login/" `
    -Method POST `
    -ContentType "application/json" `
    -Body $secondLoginBody

$secondAccessToken = $secondLogin.access

$secondHeaders = @{
    Authorization = "Bearer $secondAccessToken"
}
```

### 4.2 Login as the Test Lawyer

```powershell
$testPhone = Read-Host "Enter test lawyer phone number"
$testPassword = [System.Net.NetworkCredential]::new(
    "",
    (Read-Host "Enter test lawyer password" -AsSecureString)
).Password

$testLoginBody = @{
    phone_number = $testPhone
    password = $testPassword
} | ConvertTo-Json

$testLogin = Invoke-RestMethod `
    -Uri "http://127.0.0.1:8000/api/auth/login/" `
    -Method POST `
    -ContentType "application/json" `
    -Body $testLoginBody

$testAccessToken = $testLogin.access

$testHeaders = @{
    Authorization = "Bearer $testAccessToken"
}
```

**Important:**

- Use the phone numbers and passwords from the corresponding private credential files.
- Keep the PowerShell session open while performing tests.
- Access tokens expire after 30 minutes according to the current backend configuration.
- Never publish tokens or passwords.

## 5. Multi-Lawyer Data Isolation Testing

### Objective

Verify that each lawyer can access only their own records.

The backend applies lawyer-specific filtering to:

- Clients
- Cases
- Hearings
- Tasks
- Documents
- Notifications

### Expected Security Behavior

| Test scenario | Expected result |
|---|---|
| Second Lawyer lists clients | Only their own clients |
| Test Lawyer lists clients | Only their own clients |
| Second Lawyer requests Test Lawyer's client ID | 404 Not Found |
| Test Lawyer requests Second Lawyer's client ID | 404 Not Found |
| Lawyer attempts to update another lawyer's record | 404 Not Found |
| Lawyer attempts to delete another lawyer's record | 404 Not Found |

The same ownership checks should be verified for cases, hearings, tasks and documents.

**Note:** A 404 response is expected when a record is outside the authenticated lawyer's filtered queryset. Do not assume every unauthorized request must return 403.

## 6. Practical Client Data Isolation Tests

### 6.1 Retrieve Clients for Each Lawyer

First, retrieve the client records belonging to the Second Lawyer:

```powershell
$secondClients = Invoke-RestMethod `
    -Uri "http://127.0.0.1:8000/api/clients/" `
    -Method GET `
    -Headers $secondHeaders

$secondClients | Format-Table id, full_name, phone_number
```

Next, retrieve the client records belonging to the Test Lawyer:

```powershell
$testClients = Invoke-RestMethod `
    -Uri "http://127.0.0.1:8000/api/clients/" `
    -Method GET `
    -Headers $testHeaders

$testClients | Format-Table id, full_name, phone_number
```

**Expected result:** Each account should receive only its own client records.

Record one client ID from each lawyer's results:

```powershell
$secondClientId = Read-Host "Enter a client ID belonging to Second Lawyer"
$testClientId = Read-Host "Enter a client ID belonging to Test Lawyer"
```

### 6.2 Test Cross-Lawyer Access

Test whether the Second Lawyer can access a client belonging to the Test Lawyer:

```powershell
try {
    Invoke-RestMethod `
        -Uri "http://127.0.0.1:8000/api/clients/$testClientId/" `
        -Method GET `
        -Headers $secondHeaders

    Write-Host "FAIL: Second Lawyer accessed another lawyer's client."
}
catch {
    if ($_.Exception.Response -and
        [int]$_.Exception.Response.StatusCode -eq 404) {
        Write-Host "PASS: Access denied with 404 Not Found."
    }
    else {
        Write-Host "Unexpected result:"
        Write-Host $_.Exception.Message
    }
}
```

Now test the reverse:

```powershell
try {
    Invoke-RestMethod `
        -Uri "http://127.0.0.1:8000/api/clients/$secondClientId/" `
        -Method GET `
        -Headers $testHeaders

    Write-Host "FAIL: Test Lawyer accessed another lawyer's client."
}
catch {
    if ($_.Exception.Response -and
        [int]$_.Exception.Response.StatusCode -eq 404) {
        Write-Host "PASS: Access denied with 404 Not Found."
    }
    else {
        Write-Host "Unexpected result:"
        Write-Host $_.Exception.Message
    }
}
```

### 6.3 Expected Results

| Test | Expected result |
|---|---|
| Second Lawyer accesses own client | 200 OK |
| Test Lawyer accesses own client | 200 OK |
| Second Lawyer accesses Test Lawyer's client | 404 Not Found |
| Test Lawyer accesses Second Lawyer's client | 404 Not Found |

If either lawyer successfully retrieves another lawyer's client, investigate the client queryset and ownership filtering in `clients/views.py`.

**Important:** Run these tests using two different accounts that each have at least one client record. Do not treat an empty client list as proof that data isolation works.

## 7. Testing Data Isolation for Other Resources

The same lawyer-specific ownership rules must be verified for all remaining resources.

### 7.1 Cases

Endpoint:

```text
/api/cases/
```

Tests:

- Retrieve cases using `$secondHeaders`.
- Retrieve cases using `$testHeaders`.
- Try accessing a case ID belonging to the other lawyer.
- Try updating and deleting another lawyer's case.

Expected result: Each lawyer can access and modify only their own cases.

### 7.2 Hearings

**Verified results:**

- [x] Hearing list returns only the authenticated lawyer's hearings.
- [x] Create, retrieve, PUT, PATCH and DELETE operations work.
- [x] Cross-lawyer hearing retrieval returns HTTP 404.
- [x] Creating a hearing under another lawyer's case returns HTTP 403.
- [x] Reassigning a hearing to another lawyer's case returns HTTP 403.
- [x] Rejected reassignment does not modify the hearing.
- [x] Existing hearing records remain unchanged after testing.

Endpoint:

```text
/api/hearings/
```

Tests:

- Retrieve hearings using both lawyer accounts.
- Try accessing another lawyer's hearing ID.
- Try updating and deleting another lawyer's hearing.

Expected result: Hearings must belong to a case owned by the authenticated lawyer.

### 7.3 Tasks

Endpoint:

```text
/api/tasks/
```

Tests:

- Retrieve tasks using both lawyer accounts.
- Try accessing another lawyer's task ID.
- Try updating and deleting another lawyer's task.
- Try creating a task linked to another lawyer's case.

Expected result: A lawyer cannot access another lawyer's tasks or associate a task with another lawyer's case.

**Verified results:**

- [x] Task list returns only the authenticated lawyer's tasks.
- [x] Create, retrieve, PUT, PATCH and DELETE operations work.
- [x] Unauthenticated requests return HTTP 401.
- [x] Cross-lawyer task retrieval returns HTTP 404.
- [x] Creating a task under another lawyer's case returns HTTP 403.
- [x] Reassigning a task to another lawyer's case returns HTTP 403.
- [x] Rejected reassignment does not modify the task.
- [x] Existing task records remain unchanged after testing.

### 7.4 Documents

Endpoint:

```text
/api/documents/
```

Tests:

- Retrieve documents using both lawyer accounts.
- Try accessing another lawyer's document ID.
- Try downloading another lawyer's document.
- Try updating or deleting another lawyer's document.
- Try uploading a document linked to another lawyer's case.

**Verified results:**

- [x] Document list returns only the authenticated lawyer documents.
- [x] Upload, retrieve, PUT, PATCH, download and DELETE operations work.
- [x] Unauthenticated document requests return HTTP 401.
- [x] Cross-lawyer document retrieval, download and deletion return HTTP 404.
- [x] Uploading or reassigning a document to another lawyer case returns HTTP 403.
- [x] Rejected reassignment does not modify the document.
- [x] Original document records and files remain unchanged after testing.

### 7.5 Notifications

Endpoint:

```text
/api/notifications/
```

**Tests:**

- Retrieve notifications using both lawyer accounts.
- Verify unread and read notification filtering.
- Verify unread notification counts separately.
- Create a temporary notification through the API and verify it is assigned to the authenticated lawyer.
- Mark an individual notification as read using PATCH.
- Verify `mark_all_read/` updates unread notifications and returns the correct `updated_count`.
- Verify the unread count after marking notifications as read.
- Try accessing another lawyer's notification ID.
- Try updating another lawyer's notification.
- Try deleting another lawyer's notification.
- Verify that `mark_all_read/` affects only the authenticated lawyer's notifications.
- Verify that unauthenticated requests are rejected.
- Verify automatic notification generation for hearings 7, 3, and 1 days before.
- Run the reminder command again to verify duplicate prevention.

**Expected result:** Notifications must remain isolated between lawyers. Reminder notifications must be generated at the correct intervals without duplicates.

- [x] Notification listing, retrieval, read/unread filtering, and unread counts work.
- [x] Individual notification read status updates successfully using PATCH.
- [x] Notification creation works; the authenticated lawyer is assigned automatically.
- [x] `mark_all_read/` marks unread notifications as read and returns the correct updated count.
- [x] Final unread-count verification returned zero after the mark-all-read test.
- [ ] Cross-lawyer notification update and delete isolation re-tested in this worktree.
- [ ] Notifications are generated for hearings 7, 3 and 1 days before; duplicate prevention tested.

### 7.6 Test Results Record

Record the results after performing the tests.

| Resource | Second Lawyer | Test Lawyer | Cross-access test |
|---|---|---|---|
| Clients | PASS | PASS | PASS |
| Cases | PASS | PASS | PASS |
| Hearings | PASS | PASS | PASS |
| Tasks | PASS | PASS | PASS |
| Documents | PASS | PASS | PASS |
| Document Downloads | PASS | PASS | PASS |
| Notifications | PASS | PASS | PASS |
| Notification Updates | PASS | PASS | PASS |

Use these result labels:

- PASS - Expected security behavior confirmed.
- FAIL — Unexpected access or behavior observed.
- NOT TESTED — Test has not been performed.

## 8. Authentication and Authorization Tests

Verify the following scenarios:

| Test | Expected result |
|---|---|
| Request protected endpoint without token | 401 Unauthorized |
| Request protected endpoint with valid access token | Request accepted |
| Request with expired access token | 401 Unauthorized |
| Refresh using a valid refresh token | New access token returned |
| Refresh without supplying a refresh token | Rejected with a required-field validation error |
| Logout using a valid refresh token | Successful logout |
| Use another lawyer's access token | Only that lawyer's own data is accessible |

## 9. Final Backend Testing Checklist

Use this checklist before considering backend testing complete.

### Authentication
- [x] Registration works.
- [x] Login works for both test accounts.
- [x] JWT refresh works.
- [x] Logout works.
- [x] Profile retrieval and update work.
- [x] Password change works.
- [x] Phone number change verification works.

### Resource Management
- [x] Client CRUD operations work (create, list, retrieve, update, partial update, search, delete, and lawyer data isolation tested).
- [x] Case CRUD operations work (create, list, retrieve, update, partial update, delete, lawyer data isolation, and cross-lawyer client assignment protection tested).
- [x] Hearing CRUD operations work (create, list, retrieve, PUT, PATCH, delete, lawyer data isolation, and cross-lawyer case assignment protection tested).
- [x] Task CRUD operations work (create, list, retrieve, PUT, PATCH, delete, lawyer data isolation, and cross-lawyer case assignment protection tested).
- [x] Document CRUD operations work (upload, list, retrieve, PUT, PATCH, delete, download, and lawyer data isolation tested).
- [x] Notification listing and retrieval work.
- [x] Notification creation, individual read update, mark-all-read, and unread-count verification work.

### Security
- [x] Unauthenticated requests are rejected (tested for Client, Case, Hearing, Task, Document and Notification APIs).
- [x] Unauthenticated profile, password change, phone-change request, phone-change verification, and logout requests are rejected with HTTP 401.
- [x] Token refresh without a refresh token is rejected with the expected required-field validation error.
- [x] Second Lawyer can access only their own records (tested across all six resource types).
- [x] Test Lawyer can access only their own records (tested across all six resource types).
- [x] Cross-lawyer record access is rejected.
- [ ] Cross-lawyer update and delete attempts are rejected (hearing case reassignment and notification update isolation tested; cross-lawyer deletion attempts remain untested for other resources).
- [x] Tasks cannot be linked to another lawyer's case.
- [x] Documents cannot be linked to another lawyer's case.
- [x] Hearings cannot be created or reassigned to another lawyer's case.
- [x] Notification access and update isolation works for both lawyers.

### Hearing Reminders
- [x] Reminder command executes successfully.
- [ ] Notifications are generated for hearings 7, 3 and 1 days before.
- [ ] Duplicate reminders are prevented.
- [x] Daily Windows Task Scheduler job is configured.

### Multi-Lawyer Data Isolation Test Results

| Resource | Second Lawyer | Test Lawyer | Cross-access |
|---|---|---|---|
| Clients | PASS | PASS | PASS |
| Cases | PASS | PASS | PASS |
| Hearings | PASS | PASS | PASS |
| Tasks | PASS | PASS | PASS |
| Documents | PASS | PASS | PASS |
| Document Downloads | PASS | PASS | PASS |
| Notifications | PASS | PASS | PASS |
| Notification Updates | PASS | PASS | PASS |

**Testing note:** Cross-lawyer access attempts returned HTTP 404 (`Not Found`) in both directions. Unauthorized document downloads and notification updates were also rejected.

## 10. Testing Notes

- Run tests against a development or test database.
- Use dummy client and legal case information.
- Never expose passwords, JWT tokens or confidential legal documents.
- Record actual results instead of assuming a test passed.
- Investigate every unexpected response before considering testing complete.

For endpoint details, request fields and response formats, refer to:

`docs/API_DOCUMENTATION.md`

---

**Document:** LAWCCHECK Backend Testing Guide

**Purpose:** Development, API verification and security testing

**Status:** Testing procedures and selected execution results documented; remaining tests must be completed and recorded separately.

# Emergency Relief Fund Smart Contract

**File:** `emergency-relief-fund.clar`
**Description:**
A **secure blockchain-based emergency relief distribution system** built on the **Stacks blockchain**.
This contract ensures **transparency**, **accountability**, and **efficiency** in managing and distributing relief funds during emergencies (such as natural disasters, public crises, or humanitarian interventions).

---

## 🧭 Overview

The **Emergency Relief Fund** contract is designed to:

* Register and verify **relief partners** (organizations, field coordinators, and auditors)
* Create and manage **relief funds** for specific regions or causes
* Track **beneficiary records** and **disbursements**
* Maintain an **immutable audit trail** of all fund transfers
* Enforce **strict access control** and **validation mechanisms** to prevent misuse

---

## ⚙️ Core Features

1. **Partner Management**

   * Register and verify authorized relief partners.
   * Define partner types: **Relief Organization**, **Field Coordinator**, and **Auditor**.
   * Only verified coordinators can create and manage relief funds.

2. **Relief Fund Lifecycle**

   * Create, fund, and close emergency relief programs.
   * Each fund includes metadata (region, target amount, status, etc.).
   * Control state transitions (active → paused → closed).

3. **Beneficiary Management**

   * Register verified beneficiaries tied to a specific relief fund.
   * Allocate and track distributed amounts.
   * Prevent duplicate or invalid entries.

4. **Disbursement Tracking & Auditing**

   * Securely distribute funds to verified beneficiaries.
   * Automatically log every transaction in an immutable **audit trail**.
   * Maintain cumulative statistics of total funds distributed.

5. **Administrative Control**

   * Pause or resume contract operations in emergencies.
   * Verify partner institutions.
   * Transfer contract ownership securely.

---

## 🧩 Constants

| Constant                  | Description                                                   |
| ------------------------- | ------------------------------------------------------------- |
| `PARTNER_TYPES`           | Defines roles — `relief-org`, `field-coordinator`, `auditor`. |
| `FUND_STATUS`             | Represents fund state — `active`, `paused`, `closed`.         |
| `MAX_DISTRIBUTION_AMOUNT` | 1 billion STX — maximum allowable per transaction.            |
| `ZERO_ADDRESS`            | Placeholder for invalid principals.                           |

---

## 🚫 Error Codes

| Code                       | Description                                               |
| -------------------------- | --------------------------------------------------------- |
| `ERR_UNAUTHORIZED`         | Unauthorized actor attempted restricted action.           |
| `ERR_NOT_FOUND`            | Requested record does not exist.                          |
| `ERR_INVALID_STATE`        | Invalid state transition or paused contract.              |
| `ERR_INSUFFICIENT_FUNDS`   | Not enough funds for allocation or distribution.          |
| `ERR_INVALID_INPUT`        | Data validation failed (e.g., empty string, zero amount). |
| `ERR_DUPLICATE_ENTRY`      | Duplicate entry detected.                                 |
| `ERR_AMOUNT_EXCEEDS_LIMIT` | Amount exceeds defined maximum or fund capacity.          |

---

## 🧱 Data Structures

| Data Map              | Description                                                             |
| --------------------- | ----------------------------------------------------------------------- |
| `partners`            | Registered partners with type, verification status, and metadata.       |
| `relief-funds`        | Stores each fund’s details, status, coordinator, and balances.          |
| `beneficiary-records` | Tracks beneficiaries, allocated and received amounts, and verification. |
| `distribution-audit`  | Logs every disbursement (who sent what, to whom, and when).             |

| Data Variable       | Description                                            |
| ------------------- | ------------------------------------------------------ |
| `contract-owner`    | Address of the contract administrator.                 |
| `fund-counter`      | Incremental counter for assigning new fund IDs.        |
| `total-distributed` | Tracks the sum of all STX distributed.                 |
| `paused`            | Boolean flag for pausing/resuming contract operations. |

---

## 🔑 Core Functions

### 1. **Partner Functions**

* `register-partner(partner-type, name)`
  Register as a relief organization, field coordinator, or auditor.

* `verify-partner(partner)` *(admin only)*
  Verify a registered partner to enable fund creation or management.

---

### 2. **Relief Fund Management**

* `create-relief-fund(name, target-amount, region)`
  Create a new fund with a specific target and region (by verified coordinator).

* `contribute-to-fund(fund-id, amount)`
  Add STX to a fund’s collected amount.

* `close-relief-fund(fund-id)`
  Mark a relief fund as closed when distribution is complete.

---

### 3. **Beneficiary Management**

* `register-beneficiary(fund-id, beneficiary-ref, name, allocated-amount)`
  Register a new beneficiary under a specific fund and allocate an amount.

* `distribute-relief(fund-id, beneficiary-ref, amount)`
  Disburse allocated funds to a beneficiary and log audit trail automatically.

---

### 4. **Administrative Functions**

* `pause-contract()` — Temporarily halt contract operations.
* `resume-contract()` — Resume paused contract operations.
* `transfer-ownership(new-owner)` — Transfer administrative rights to another principal.

---

## 🔍 Read-Only Functions

| Function                                           | Description                                         |
| -------------------------------------------------- | --------------------------------------------------- |
| `get-partner(partner)`                             | Returns partner’s details and status.               |
| `get-relief-fund(fund-id)`                         | Retrieves a fund’s metadata and current status.     |
| `get-beneficiary-record(fund-id, beneficiary-ref)` | Retrieves beneficiary data for a specific fund.     |
| `get-total-distributed()`                          | Returns total STX distributed through the contract. |
| `is-contract-paused()`                             | Returns current contract status (paused or active). |

---

## 🧠 Validation Rules

* Inputs (names, references) must be non-empty and within defined character limits.
* Only **verified coordinators** can create and manage funds.
* Disbursement amounts must not exceed **allocated** or **target** balances.
* Contract owner exclusively controls **verification** and **administrative actions**.

---

## 🔐 Security & Auditability

* **Access Control:** Strict role-based restrictions prevent unauthorized fund manipulation.
* **Immutable Audit Trail:** Every fund disbursement is recorded on-chain.
* **Emergency Pause:** The contract can be paused during irregular or malicious activities.
* **Ownership Transfer:** Ensures administrative flexibility without compromising control.

---

## 🧾 Example Workflow

1. **Relief Organization** registers as a partner.
2. **Admin** verifies the organization.
3. The verified **Coordinator** creates a relief fund for a flood-affected region.
4. Donors **contribute STX** to the fund.
5. The coordinator **registers beneficiaries** and allocates funds.
6. Relief funds are **distributed** with all transactions logged automatically.
7. Once distribution is complete, the fund is **closed** for transparency.

---

## 🏁 Summary

The `emergency-relief-fund.clar` contract provides a **decentralized, tamper-proof** system for managing humanitarian aid and relief efforts.
It enables **trusted partners** to administer funds, ensures **traceable disbursements**, and builds **public trust** through verifiable transparency.

> This contract is ideal for NGOs, government agencies, and humanitarian coalitions aiming to digitize and decentralize emergency fund management on the blockchain.

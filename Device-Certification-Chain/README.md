# Medical Device Compliance Registry Smart Contract

## Overview

A comprehensive blockchain-based system for managing the complete lifecycle of medical devices. This smart contract provides immutable tracking of medical devices from manufacturing through retirement, including registration, stage transitions, regulatory certifications, ownership transfers, and complete audit trails.

## Features

- Device registration and lifecycle management
- Stage transition tracking with immutable history
- Regulatory certification management
- Ownership transfer capabilities
- Authorization and access control
- Comprehensive audit trails

## Lifecycle Stages

The contract supports five distinct lifecycle stages:

1. **Manufacturing** (u1) - Initial production phase
2. **Quality Testing** (u2) - Testing and validation phase
3. **Operational** (u3) - Active deployment and use
4. **Under Maintenance** (u4) - Maintenance and repair phase
5. **Decommissioned** (u5) - Retired from service

## Certification Types

The system supports multiple regulatory certification types:

1. **FDA Approval** (u1)
2. **CE Marking** (u2)
3. **ISO Compliance** (u3)
4. **Safety Validation** (u4)
5. **Quality Assurance** (u5)

## Core Functions

### Device Management

#### register-new-device
Registers a new medical device with an initial lifecycle stage.

**Parameters:**
- `device-id` (uint) - Unique identifier for the device (1-999999999)
- `initial-lifecycle-stage` (uint) - Starting lifecycle stage

**Authorization:** Contract administrator or any principal (if starting at manufacturing stage)

**Returns:** `(response bool uint)`

#### transition-lifecycle-stage
Transitions a device to a new lifecycle stage.

**Parameters:**
- `device-id` (uint) - Device identifier
- `target-lifecycle-stage` (uint) - Target stage to transition to

**Authorization:** Device owner or contract administrator

**Returns:** `(response bool uint)`

#### transfer-device-ownership
Transfers ownership of a device to a new principal.

**Parameters:**
- `device-id` (uint) - Device identifier
- `incoming-owner` (principal) - New owner's principal address

**Authorization:** Current device owner or contract administrator

**Returns:** `(response bool uint)`

### Certification Management

#### approve-certifier
Authorizes a principal to issue certifications of a specific type.

**Parameters:**
- `certifier-principal` (principal) - Principal to authorize
- `certification-scope` (uint) - Certification type they can issue

**Authorization:** Contract administrator only

**Returns:** `(response bool uint)`

#### revoke-certifier
Revokes certification authority from a principal.

**Parameters:**
- `certifier-principal` (principal) - Principal to revoke
- `certification-scope` (uint) - Certification type to revoke

**Authorization:** Contract administrator only

**Returns:** `(response bool uint)`

#### grant-certification
Issues a regulatory certification for a device.

**Parameters:**
- `device-id` (uint) - Device identifier
- `certification-category` (uint) - Type of certification

**Authorization:** Approved certification authority for the specific scope

**Returns:** `(response bool uint)`

#### revoke-certification
Revokes an existing certification.

**Parameters:**
- `device-id` (uint) - Device identifier
- `certification-category` (uint) - Certification type to revoke

**Authorization:** Certifying authority or contract administrator

**Returns:** `(response bool uint)`

### Read-Only Functions

#### retrieve-device-history
Returns the complete lifecycle history of a device.

**Parameters:**
- `device-id` (uint) - Device identifier

**Returns:** `(response (list 10 {stage: uint, timestamp: uint}) uint)`

#### get-device-stage
Returns the current lifecycle stage of a device.

**Parameters:**
- `device-id` (uint) - Device identifier

**Returns:** `(response uint uint)`

#### check-certification-validity
Checks if a device has a valid certification of a specific type.

**Parameters:**
- `device-id` (uint) - Device identifier
- `certification-category` (uint) - Certification type

**Returns:** `(response bool uint)`

#### get-certification-info
Retrieves detailed information about a certification.

**Parameters:**
- `device-id` (uint) - Device identifier
- `certification-category` (uint) - Certification type

**Returns:** `(response (optional {certifying-authority: principal, issuance-timestamp: uint, currently-valid: bool, expiration-timestamp: (optional uint)}) uint)`

#### get-device-info
Retrieves ownership and timestamp information for a device.

**Parameters:**
- `device-id` (uint) - Device identifier

**Returns:** `(response {owner: principal, registered-at: uint, updated-at: uint} uint)`

#### get-system-info
Returns system-wide statistics and configuration.

**Returns:** `(response {total-registered-devices: uint, current-timestamp: uint, system-admin: principal} uint)`

#### get-certifier-status
Checks the authorization status of a certification authority.

**Parameters:**
- `certifier-principal` (principal) - Principal to check
- `certification-scope` (uint) - Certification type

**Returns:** `(response (optional {authorization-active: bool, authorization-timestamp: uint, authorizing-administrator: principal}) uint)`

#### verify-administrator-role
Verifies if a principal has administrative privileges.

**Parameters:**
- `calling-principal` (principal) - Principal to verify

**Returns:** `bool`

## Error Codes

- `u100` - ERR-UNAUTHORIZED-ACCESS: Caller lacks required permissions
- `u101` - ERR-DEVICE-NOT-REGISTERED: Device identifier not found
- `u102` - ERR-INVALID-STAGE-TRANSITION: Invalid lifecycle stage transition
- `u103` - ERR-UNRECOGNIZED-LIFECYCLE-STAGE: Invalid lifecycle stage value
- `u104` - ERR-INVALID-CERTIFICATION-TYPE: Invalid certification type
- `u105` - ERR-CERTIFICATION-ALREADY-EXISTS: Certification already issued
- `u106` - ERR-CERTIFICATION-NOT-FOUND: Certification does not exist
- `u107` - ERR-INVALID-PRINCIPAL-ADDRESS: Invalid principal address
- `u108` - ERR-DEVICE-ALREADY-REGISTERED: Device already exists

## Access Control

The contract implements a role-based access control system:

- **Contract Administrator**: Full system control, can override most restrictions
- **Device Owners**: Can modify their own devices and transfer ownership
- **Certification Authorities**: Can issue and revoke certifications within their scope
- **General Users**: Can register new devices starting at manufacturing stage

## Data Storage

The contract maintains four primary data structures:

1. **medical-device-records**: Core device information and lifecycle history
2. **regulatory-certification-registry**: Certification records linked to devices
3. **approved-certification-authorities**: Authorized certifiers and their scopes
4. **ownership-transfer-history**: Historical record of ownership changes

## Audit Trail

Every state-changing operation is timestamped using a sequential counter, ensuring:
- Chronological ordering of all events
- Complete traceability of device lifecycle
- Immutable history of certifications
- Ownership transfer tracking

## Usage Example

```clarity
;; Register a new device
(contract-call? .medical-device-registry register-new-device u12345 u1)

;; Transition to quality testing
(contract-call? .medical-device-registry transition-lifecycle-stage u12345 u2)

;; Authorize a certifier
(contract-call? .medical-device-registry approve-certifier 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1)

;; Grant FDA approval
(contract-call? .medical-device-registry grant-certification u12345 u1)

;; Check device history
(contract-call? .medical-device-registry retrieve-device-history u12345)
```
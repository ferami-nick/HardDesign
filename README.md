# HardDesign

On-chain IP registry for tokenizing electronic hardware designs and component layout patents on the Stacks blockchain.

## Overview

HardDesign is a smart contract system that enables creators and inventors to register, tokenize, and manage electronic hardware designs and component layout patents on the blockchain. The contract provides a decentralized registry for intellectual property rights, ownership tracking, licensing mechanisms, and transfer capabilities for hardware designs.

## Features

- **Design Registration**: Register electronic hardware designs with cryptographic hashing for integrity verification
- **Patent Filing**: Associate patents with registered designs, including expiration tracking
- **Ownership Management**: Track design ownership with complete transfer history
- **Licensing System**: Grant and revoke licenses with customizable royalty rates and expiration dates
- **Metadata Storage**: Store design metadata URIs for off-chain data references
- **Category Organization**: Classify designs by category for better organization
- **Design Status Tracking**: Manage design lifecycle with status indicators (Active, Suspended, Transferred)
- **User Portfolio**: Track all designs owned by a specific user
- **Registration Fees**: Configurable registration fee system with contract owner controls
- **Transfer History**: Complete audit trail of all design ownership transfers

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Contract Information
- **Contract Name**: HardDesign
- **Version**: 1.0.0
- **Default Registration Fee**: 0.1 STX (100,000 microSTX)

### Data Structures

#### Design Registry
Each registered design contains:
- Owner principal
- Design name (up to 100 ASCII characters)
- Design hash (32-byte buffer for cryptographic verification)
- Metadata URI (up to 256 ASCII characters)
- Registration block height
- Status (Active, Suspended, or Transferred)
- Category (up to 50 ASCII characters)

#### Patent Registry
Each filed patent contains:
- Owner principal
- Associated design ID
- Patent number (up to 50 ASCII characters)
- Patent hash (32-byte buffer)
- Description (up to 256 ASCII characters)
- Filed block height
- Expiration block height

#### License Agreement
Each license contains:
- Licensor principal
- Granted block height
- Expiration block height
- Royalty rate (in basis points, max 10000 = 100%)
- Active status flag

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-DESIGN-NOT-FOUND | Design ID does not exist |
| u102 | ERR-DESIGN-ALREADY-EXISTS | Design already exists in registry |
| u103 | ERR-INVALID-METADATA | Invalid or empty metadata provided |
| u104 | ERR-TRANSFER-FAILED | Design transfer operation failed |
| u105 | ERR-ALREADY-LICENSED | License already exists for this design and licensee |
| u106 | ERR-LICENSE-NOT-FOUND | License does not exist |

### Status Constants

- **STATUS-ACTIVE** (u1): Design is active and operational
- **STATUS-SUSPENDED** (u2): Design is temporarily suspended
- **STATUS-TRANSFERRED** (u3): Design has been transferred to a new owner

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) >= 2.0.0
- [Node.js](https://nodejs.org/) >= 16.x (optional, for testing utilities)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd HardDesign
```

2. Navigate to the contract directory:
```bash
cd HardDesign_contract
```

3. Install dependencies (if using Node.js utilities):
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run the Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Register a Hardware Design

```clarity
(contract-call? .HardDesign register-design
    "PCB-Layout-V1"                           ;; design-name
    0x1234567890abcdef...                     ;; design-hash (32 bytes)
    "ipfs://QmX...metadata.json"              ;; metadata-uri
    "Circuit Board"                           ;; category
)
;; Returns: (ok u0) - design ID 0
```

### File a Patent for a Design

```clarity
(contract-call? .HardDesign file-patent
    u0                                        ;; design-id
    "US-PAT-12345678"                        ;; patent-number
    0xabcdef1234567890...                    ;; patent-hash (32 bytes)
    "Component layout patent for PCB design" ;; description
    u52560                                    ;; expires-at (block height)
)
;; Returns: (ok u0) - patent ID 0
```

### Transfer Design Ownership

```clarity
(contract-call? .HardDesign transfer-design
    u0                                        ;; design-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; new-owner
)
;; Returns: (ok true)
```

### Grant a License

```clarity
(contract-call? .HardDesign grant-license
    u0                                        ;; design-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; licensee
    u52560                                    ;; expires-at (block height)
    u500                                      ;; royalty-rate (5% = 500 basis points)
)
;; Returns: (ok true)
```

### Revoke a License

```clarity
(contract-call? .HardDesign revoke-license
    u0                                        ;; design-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; licensee
)
;; Returns: (ok true)
```

### Update Design Metadata

```clarity
(contract-call? .HardDesign update-metadata
    u0                                        ;; design-id
    "ipfs://QmY...updated-metadata.json"     ;; new-metadata-uri
)
;; Returns: (ok true)
```

### Query Design Information

```clarity
;; Get design details
(contract-call? .HardDesign get-design u0)

;; Check if caller is owner
(contract-call? .HardDesign is-design-owner u0 tx-sender)

;; Get user's design count
(contract-call? .HardDesign get-user-design-count tx-sender)

;; Get total designs registered
(contract-call? .HardDesign get-total-designs)

;; Get license details
(contract-call? .HardDesign get-license u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get transfer history
(contract-call? .HardDesign get-design-transfer u0 u0)
(contract-call? .HardDesign get-design-transfer-count u0)
```

## Contract Functions Documentation

### Public Functions

#### register-design
Registers a new hardware design in the registry.

**Parameters:**
- `design-name` (string-ascii 100): Name of the hardware design
- `design-hash` (buff 32): Cryptographic hash of the design files
- `metadata-uri` (string-ascii 256): URI pointing to design metadata
- `category` (string-ascii 50): Design category/classification

**Returns:** `(ok uint)` - The newly created design ID

**Fee:** Requires payment of registration fee (default 0.1 STX)

**Access:** Public

---

#### file-patent
Files a patent associated with a registered design.

**Parameters:**
- `design-id` (uint): ID of the associated design
- `patent-number` (string-ascii 50): Official patent number
- `patent-hash` (buff 32): Cryptographic hash of patent documentation
- `description` (string-ascii 256): Patent description
- `expires-at` (uint): Block height when patent expires

**Returns:** `(ok uint)` - The newly created patent ID

**Access:** Design owner only

---

#### transfer-design
Transfers design ownership to a new principal.

**Parameters:**
- `design-id` (uint): ID of the design to transfer
- `new-owner` (principal): Address of the new owner

**Returns:** `(ok true)` on success

**Access:** Current design owner only

**Side Effects:**
- Updates design owner
- Records transfer in history
- Adds design to new owner's portfolio
- Changes design status to TRANSFERRED

---

#### grant-license
Grants a license to use a design.

**Parameters:**
- `design-id` (uint): ID of the design to license
- `licensee` (principal): Address of the licensee
- `expires-at` (uint): Block height when license expires
- `royalty-rate` (uint): Royalty percentage in basis points (0-10000)

**Returns:** `(ok true)` on success

**Access:** Design owner only

**Validations:**
- Licensee must not already have an active license
- Expiration must be in the future
- Royalty rate must not exceed 100% (10000 basis points)

---

#### revoke-license
Revokes a previously granted license.

**Parameters:**
- `design-id` (uint): ID of the licensed design
- `licensee` (principal): Address of the licensee

**Returns:** `(ok true)` on success

**Access:** Licensor only

---

#### update-metadata
Updates the metadata URI for a design.

**Parameters:**
- `design-id` (uint): ID of the design
- `new-metadata-uri` (string-ascii 256): New metadata URI

**Returns:** `(ok true)` on success

**Access:** Design owner only

---

#### update-design-status
Updates the status of a design.

**Parameters:**
- `design-id` (uint): ID of the design
- `new-status` (uint): New status value (1=Active, 2=Suspended, 3=Transferred)

**Returns:** `(ok true)` on success

**Access:** Design owner only

---

#### set-registration-fee
Updates the registration fee for new designs.

**Parameters:**
- `new-fee` (uint): New fee amount in microSTX

**Returns:** `(ok true)` on success

**Access:** Contract owner only

---

#### withdraw-fees
Withdraws collected registration fees from the contract.

**Parameters:**
- `amount` (uint): Amount to withdraw in microSTX
- `recipient` (principal): Address to receive the funds

**Returns:** `(ok true)` on success

**Access:** Contract owner only

---

### Read-Only Functions

#### get-design
Retrieves design details by ID.

**Parameters:**
- `design-id` (uint): The design ID to query

**Returns:** `(ok (optional {...}))` - Design data if found

---

#### get-patent
Retrieves patent details by ID.

**Parameters:**
- `patent-id` (uint): The patent ID to query

**Returns:** `(ok (optional {...}))` - Patent data if found

---

#### is-design-owner
Checks if a principal is the owner of a design.

**Parameters:**
- `design-id` (uint): The design ID to check
- `caller` (principal): The principal to verify

**Returns:** `(ok bool)` - true if caller is owner

---

#### get-license
Retrieves license details for a design and licensee.

**Parameters:**
- `design-id` (uint): The design ID
- `licensee` (principal): The licensee address

**Returns:** `(ok (optional {...}))` - License data if found

---

#### get-total-designs
Returns the total number of designs registered.

**Returns:** `(ok uint)` - Total design count

---

#### get-total-patents
Returns the total number of patents filed.

**Returns:** `(ok uint)` - Total patent count

---

#### get-user-design-count
Returns the number of designs owned by a user.

**Parameters:**
- `owner` (principal): The user's address

**Returns:** `(ok {count: uint})` - Design count for user

---

#### get-user-design
Retrieves a specific design from a user's portfolio.

**Parameters:**
- `owner` (principal): The user's address
- `index` (uint): Index in user's design list

**Returns:** `(ok (optional {design-id: uint}))` - Design ID if found

---

#### get-registration-fee
Returns the current registration fee.

**Returns:** `(ok uint)` - Current fee in microSTX

---

#### get-design-transfer
Retrieves a specific transfer record.

**Parameters:**
- `design-id` (uint): The design ID
- `transfer-index` (uint): Transfer record index

**Returns:** `(ok (optional {...}))` - Transfer record if found

---

#### get-design-transfer-count
Returns the number of times a design has been transferred.

**Parameters:**
- `design-id` (uint): The design ID

**Returns:** `(ok {count: uint})` - Transfer count

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet deployments generate --testnet
```

2. Update the deployment plan in `deployments/default.testnet-plan.yaml`

3. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Generate mainnet deployment configuration:
```bash
clarinet deployments generate --mainnet
```

2. Review and update `deployments/default.mainnet-plan.yaml`

3. Ensure sufficient STX for deployment fees

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Using Stacks CLI

Alternatively, deploy using the Stacks CLI:

```bash
stx deploy_contract \
  HardDesign \
  ./HardDesign_contract/contracts/HardDesign.clar \
  --network mainnet \
  --fee 100000
```

### Post-Deployment

After deployment, verify the contract:

1. Check contract source on Stacks Explorer
2. Test read-only functions
3. Perform test registration (on testnet)
4. Verify events are emitting correctly

## Security Notes

### Access Control

- **Design Ownership**: Only the registered owner can transfer, update metadata, or change status
- **Patent Filing**: Only design owners can file patents for their designs
- **Licensing**: Only design owners can grant licenses; only licensors can revoke
- **Contract Administration**: Only the contract deployer can modify fees or withdraw funds

### Best Practices

1. **Hash Verification**: Always store the cryptographic hash of design files on-chain for integrity verification
2. **Metadata Storage**: Use decentralized storage (IPFS, Arweave) for design metadata and reference via URI
3. **Private Data**: Never store sensitive or proprietary design details directly on-chain
4. **License Terms**: Off-chain legal agreements should complement on-chain license records
5. **Patent Validation**: Verify patent numbers and status through official patent offices
6. **Transfer Confirmations**: Ensure both parties agree before transferring design ownership
7. **Royalty Collection**: Implement separate payment mechanisms for royalty collection based on license terms

### Known Limitations

1. **No Built-in Royalty Distribution**: The contract tracks royalty rates but does not automatically enforce or collect payments
2. **License Enforcement**: License compliance must be enforced off-chain through legal mechanisms
3. **Patent Verification**: The contract does not verify patent authenticity with patent offices
4. **No Multi-Signature Support**: Design operations require single-owner authorization
5. **Block Height Expiration**: License and patent expirations use block heights, not timestamps
6. **No Fractional Ownership**: Each design has a single owner; no built-in support for co-ownership

### Audit Recommendations

Before mainnet deployment for high-value use cases:

1. Conduct professional smart contract audit
2. Test all functions thoroughly on testnet
3. Verify access control mechanisms
4. Test edge cases and error conditions
5. Review gas/fee economics
6. Implement monitoring for contract activity
7. Consider implementing emergency pause functionality
8. Establish incident response procedures

### Disclaimer

This smart contract is provided as-is without warranties. Users should:

- Understand the risks of blockchain-based IP registration
- Consult legal professionals for IP protection strategies
- Maintain off-chain backups of all design files and documentation
- Verify the contract has been properly audited before high-value usage
- Recognize that on-chain registration does not replace official patent filings

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions:

- Open an issue on GitHub
- Review existing documentation
- Check Clarity language reference: https://docs.stacks.co/clarity

## Acknowledgments

Built on the Stacks blockchain using the Clarity smart contract language.

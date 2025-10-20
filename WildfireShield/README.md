# WildfireShield - Forest Protection System Funding

## Overview

WildfireShield is a blockchain-based crowdfunding platform for wildfire prevention and forest protection infrastructure. The smart contract enables ranger organizations to deploy protection systems while receiving community funding, with transparent checkpoint-based progress tracking.

## Key Features

- **Community-Funded Protection**: Decentralized funding for wildfire prevention systems
- **Checkpoint Verification**: Staged deployment tracking ensures accountability
- **Urgent Response**: Time-sensitive deployment windows for critical protection needs
- **Guardian Refunds**: Automatic returns for cancelled or timeout deployments
- **Transparent Deployment**: All protection activities recorded on-chain
- **Progressive Funding**: Funds released as deployment checkpoints are verified

## 🔄 How It Works

### For Ranger Chiefs (Protection Coordinators)

1. **Setup Deployment**: Initialize forest protection project with funding quota
2. **Accept Donations**: Receive support from concerned guardians
3. **Verify Checkpoints**: Confirm deployment milestones as systems are installed
4. **Deploy Systems**: Access funds progressively as checkpoints are verified

### For Guardians (Community Donors)

1. **Find Deployments**: Browse active forest protection initiatives
2. **Donate Funds**: Contribute STX tokens to safeguard forests
3. **Track Deployment**: Monitor checkpoint verification progress
4. **Claim Refunds**: Recover donations from cancelled or timed-out deployments

## 📖 Smart Contract Functions

### Public Functions

#### `setup-deployment`
Initializes a new forest protection system deployment.

```clarity
(setup-deployment (funding-quota uint) (deployment-checkpoints uint) (deadline uint))
```

**Parameters:**
- `funding-quota`: Total STX tokens required (must be > 0)
- `deployment-checkpoints`: Number of verification checkpoints (1-10)
- `deadline`: Deployment deadline in blocks (max 52,560 blocks ≈ 1 year)

**Returns:** `(ok deployment-id)` on success

**Example:**
```clarity
;; Setup sensor network: 30,000 STX, 7 checkpoints, 12,000 block deadline
(setup-deployment u30000 u7 u12000)
```

---

#### `donate-to-deployment`
Contribute funds to a forest protection deployment.

```clarity
(donate-to-deployment (deployment-id uint) (donation uint))
```

**Parameters:**
- `deployment-id`: ID of the deployment to support
- `donation`: Amount of STX to donate (must be > 0)

**Returns:** `(ok true)` if donation accepted, `(ok false)` if quota reached

**Requirements:**
- Deployment must be in BLUEPRINT state
- Deployment must not have timed out
- Donation must be > 0

---

#### `verify-checkpoint`
Mark a deployment checkpoint as verified (Ranger Chief only).

```clarity
(verify-checkpoint (deployment-id uint))
```

**Parameters:**
- `deployment-id`: ID of the deployment

**Returns:** `(ok true)` on successful checkpoint verification

**Requirements:**
- Caller must be ranger chief
- Deployment must be in BLUEPRINT state
- Deployment must not have timed out
- Checkpoints remaining to verify

---

#### `collect-deployment-funds`
Withdraw funds after all checkpoints verified (Ranger Chief only).

```clarity
(collect-deployment-funds (deployment-id uint))
```

**Parameters:**
- `deployment-id`: ID of the deployment

**Returns:** `(ok true)` if funds transferred successfully

**Requirements:**
- Caller must be ranger chief
- Deployment must be in DEPLOYED state
- Funding quota must be met
- Deployment must not have timed out

---

#### `claim-refund`
Reclaim donation from cancelled or timed-out deployment (Guardian only).

```clarity
(claim-refund (deployment-id uint))
```

**Parameters:**
- `deployment-id`: ID of the deployment

**Returns:** `(ok true)` if refund processed successfully

**Requirements:**
- Deployment must be in BLUEPRINT state
- Deployment failed to complete checkpoints OR timed out

---

### Read-Only Functions

Query deployment and donation data:

```clarity
;; Get deployment details
(map-get? protection-deployments deployment-id)

;; Get guardian donation
(map-get? guardian-donations {deployment-id: u1, guardian: 'SP123...})
```

## 📊 Deployment States

| State | Value | Description |
|-------|-------|-------------|
| `STATE-BLUEPRINT` | u1 | Planning and funding phase, checkpoints being verified |
| `STATE-DEPLOYED` | u2 | All checkpoints verified, system operational |
| `STATE-CANCELLED` | u3 | Deployment cancelled or aborted |
| `STATE-TIMEOUT` | u4 | Deadline exceeded without completion |

## ⚠️ Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR_DEPLOYMENT_NOT_FOUND` | u400 | Deployment ID does not exist |
| `ERR_QUOTA_EXCEEDED` | u401 | Deployment has reached funding quota |
| `ERR_DEPLOYMENT_ABORTED` | u402 | Deployment failed or was cancelled |
| `ERR_NOT_RANGER_CHIEF` | u403 | Caller is not the ranger chief |
| `ERR_CHECKPOINTS_INCOMPLETE` | u404 | Not all checkpoints verified |
| `ERR_INVALID_QUOTA` | u405 | Funding quota must be > 0 |
| `ERR_INVALID_CHECKPOINTS` | u406 | Checkpoints must be 1-10 |
| `ERR_INVALID_DONATION` | u407 | Donation must be > 0 |
| `ERR_INVALID_DEPLOYMENT_ID` | u408 | Deployment ID is invalid |
| `ERR_INVALID_STATE` | u409 | Operation not allowed in current state |
| `ERR_DEPLOYMENT_TIMEOUT` | u410 | Deployment deadline has passed |
| `ERR_INVALID_DEADLINE` | u411 | Deadline must be 1-52,560 blocks |

## 💡 Usage Examples

### Example 1: Successful Protection System Deployment

```clarity
;; 1. Ranger chief sets up fire sensor network deployment
(contract-call? .wildfireShield setup-deployment u50000 u6 u18000)
;; Returns: (ok u0) - Deployment ID is 0

;; 2. Guardians donate funds
(contract-call? .wildfireShield donate-to-deployment u0 u15000)
(contract-call? .wildfireShield donate-to-deployment u0 u20000)
(contract-call? .wildfireShield donate-to-deployment u0 u15000)
;; Total: 50,000 STX donated

;; 3. Ranger verifies deployment checkpoints
(contract-call? .wildfireShield verify-checkpoint u0)  ;; Site survey
(contract-call? .wildfireShield verify-checkpoint u0)  ;; Equipment procurement
(contract-call? .wildfireShield verify-checkpoint u0)  ;; Installation phase 1
(contract-call? .wildfireShield verify-checkpoint u0)  ;; Installation phase 2
(contract-call? .wildfireShield verify-checkpoint u0)  ;; System testing
(contract-call? .wildfireShield verify-checkpoint u0)  ;; System activation
;; All checkpoints verified - state changes to DEPLOYED

;; 4. Ranger collects funds
(contract-call? .wildfireShield collect-deployment-funds u0)
;; Funds transferred to ranger chief
```

### Example 2: Deployment Timeout with Refunds

```clarity
;; 1. Setup emergency fire break deployment
(contract-call? .wildfireShield setup-deployment u40000 u5 u8000)
;; Returns: (ok u1)

;; 2. Partial donations received
(contract-call? .wildfireShield donate-to-deployment u1 u10000)

;; 3. Only some checkpoints verified
(contract-call? .wildfireShield verify-checkpoint u1)
(contract-call? .wildfireShield verify-checkpoint u1)

;; 4. Deadline passes (block-height > cutoff-block)

;; 5. Guardian claims refund
(contract-call? .wildfireShield claim-refund u1)
;; Returns: (ok true) - 10,000 STX refunded
```

### Example 3: Multi-Region Protection Network

```clarity
;; Northern forest zone - early warning system
(contract-call? .wildfireShield setup-deployment u35000 u5 u15000)

;; Eastern forest zone - firebreak maintenance
(contract-call? .wildfireShield setup-deployment u25000 u4 u12000)

;; Southern forest zone - water reservoir system
(contract-call? .wildfireShield setup-deployment u60000 u8 u20000)

;; Guardians can support multiple regions
(contract-call? .wildfireShield donate-to-deployment u2 u10000)
(contract-call? .wildfireShield donate-to-deployment u3 u8000)
(contract-call? .wildfireShield donate-to-deployment u4 u15000)
```

## 🔒 Security Features

### Input Validation
- Funding quotas must be positive values
- Checkpoint count limited to 1-10 stages
- Deadlines capped at reasonable durations
- Deployment IDs validated against counter

### Authorization
- Only ranger chiefs can verify checkpoints
- Only ranger chiefs can collect deployment funds
- Only guardians can claim their specific donations

### State Management
- State transitions enforced logically
- Timeout checks prevent operations on expired deployments
- Checkpoint completion verified before fund collection

### Fund Safety
- Atomic STX transfers using `try!`
- Refunds only for cancelled/timed-out deployments
- Proportional fund release based on checkpoint verification

## 🧪 Testing

### Unit Tests

```clarity
;; Test deployment setup
(define-public (test-setup-deployment)
  (let ((result (contract-call? .wildfireShield setup-deployment u30000 u5 u15000)))
    (asserts! (is-ok result) (err "Setup failed"))
    (ok true)))

;; Test donation
(define-public (test-donate)
  (begin
    (contract-call? .wildfireShield setup-deployment u30000 u5 u15000)
    (let ((result (contract-call? .wildfireShield donate-to-deployment u0 u10000)))
      (asserts! (is-ok result) (err "Donation failed"))
      (ok true))))

;; Test checkpoint verification
(define-public (test-verify-checkpoint)
  (begin
    (contract-call? .wildfireShield setup-deployment u30000 u5 u15000)
    (let ((result (contract-call? .wildfireShield verify-checkpoint u0)))
      (asserts! (is-ok result) (err "Verification failed"))
      (ok true))))
```

### Integration Scenarios

1. **Full Deployment**: Setup → Fund → Verify All → Collect
2. **Partial Deployment**: Setup → Partial Fund → Timeout → Refund
3. **Multi-Deployment**: Multiple concurrent protection systems
4. **Edge Cases**: Quota exact matches, final checkpoint verification

## 🚀 Deployment

### Prerequisites
- Stacks blockchain infrastructure
- Clarity development tools
- STX tokens for gas fees

### Deployment Steps

1. **Local Testing**
```bash
clarinet console
```

2. **Testnet Deployment**
```bash
clarinet contract deploy wildfireShield --testnet
```

3. **Function Verification**
```bash
clarinet contract call wildfireShield setup-deployment u50000 u6 u15000 --testnet
```

4. **Integration Testing**
- Create test deployments
- Execute test donations
- Verify checkpoint system
- Confirm refund mechanism

5. **Mainnet Deployment**
```bash
clarinet contract deploy wildfireShield --mainnet
```

## 🌲 Protection System Types

### Deployment Categories

- **Early Warning**: Sensor networks and monitoring systems
- **Firebreaks**: Physical barriers and cleared zones
- **Water Systems**: Reservoir and irrigation infrastructure
- **Equipment Caches**: Strategic firefighting supply depots
- **Communication**: Emergency alert and coordination networks
- **Access Roads**: Rapid response route development

## 📈 Future Enhancements

- Geographic mapping integration (GIS data)
- Real-time sensor data feeds
- Weather integration for risk assessment
- Multi-organization coordination features
- Equipment tracking and inventory
- Training program funding integration
- Emergency response protocol automation
- Drone surveillance system integration

# 🎓 Scholarship Funds DAO

A decentralized autonomous organization for managing and voting on scholarship distributions. Students can propose recipients and vote democratically on funding decisions.

## 📋 Features

- 🏫 **Student Registration**: Students can register to participate in voting
- 💰 **Fund Deposits**: Anyone can contribute to the scholarship fund
- 📝 **Proposal Creation**: Registered students can propose scholarship recipients
- 🗳️ **Democratic Voting**: Students vote on scholarship proposals
- ✅ **Automatic Execution**: Approved proposals are executed after voting period
- 🚨 **Emergency Controls**: Contract owner can withdraw funds if needed

## 🚀 Quick Start

### Deploy the Contract

```bash
clarinet deploy
```

### Register as a Student

```bash
clarinet console
(contract-call? .scholarship-funds-dao register-student)
```

### Deposit Funds

```bash
(contract-call? .scholarship-funds-dao deposit-funds)
```

### Propose a Scholarship

```bash
(contract-call? .scholarship-funds-dao propose-scholarship 'SP1EXAMPLE... u1000 "Scholarship for computer science student")
```

### Vote on a Proposal

```bash
(contract-call? .scholarship-funds-dao vote-proposal u1 true)
```

### Execute Approved Proposal

```bash
(contract-call? .scholarship-funds-dao execute-proposal u1)
```

## 📖 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `register-student` | Register as a voting student | None |
| `deposit-funds` | Contribute STX to scholarship fund | None |
| `propose-scholarship` | Create new scholarship proposal | recipient, amount, description |
| `vote-proposal` | Vote on existing proposal | proposal-id, vote (true/false) |
| `execute-proposal` | Execute approved proposal after voting period | proposal-id |
| `emergency-withdraw` | Owner-only emergency fund withdrawal | None |
| `update-voting-period` | Owner-only voting period adjustment | new-period |
| `get-proposal-status` | Get detailed proposal status | proposal-id |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-proposal` | Get proposal details | Proposal data or none |
| `get-student` | Check if address is registered student | Boolean |
| `get-total-funds` | Get total available funds | Amount in STX |
| `get-proposal-count` | Get number of proposals | Count |
| `get-student-vote` | Get student's vote on proposal | Vote data or none |
| `is-proposal-approved` | Check if proposal is approved | Boolean |
| `is-proposal-active` | Check if proposal is still active | Boolean |
| `get-contract-info` | Get contract overview | Contract statistics |

## 🔧 Configuration

- **Voting Period**: 1440 blocks (approximately 24 hours)
- **Minimum Proposal Amount**: 1 STX
- **Voting Requirements**: Simple majority (votes-for > votes-against)

## 🏛️ Governance Rules

1. 📝 Only registered students can propose and vote
2. ⏰ Voting period is 1440 blocks after proposal creation
3. 📊 Simple majority required for approval
4. 🚫 Students can only vote once per proposal
5. ✨ Proposals execute automatically after voting period ends
6. 💸 Sufficient funds must be available for execution

## 🛡️ Security Features

- 🔒 Access control for student registration
- ⚡ Duplicate vote prevention
- 💰 Fund balance validation
- ⏲️ Time-based proposal expiration
- 👑 Owner emergency controls

## 🧪 Testing

```bash
clarinet test
```

## 📄 Error Codes

| Code | Description |
|------|-------------|
| u1 | Unauthorized access |
| u2 | Already registered |
| u3 | Not registered student |
| u4 | Proposal not found |
| u5 | Already voted |
| u6 | Insufficient funds |
| u7 | Proposal expired |
| u8 | Proposal not approved |
| u9 | Invalid amount |

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📜 License

MIT License - see LICENSE file for details

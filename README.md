# 🎬 Script Co-Creation DApp

A collaborative script writing platform on Stacks where writers can co-create scripts, vote on plot changes, and share revenue transparently.

## 🚀 Features

- **📝 Script Creation**: Writers can create new collaborative scripts
- **🤝 Contributor Management**: Join scripts and manage contribution percentages
- **🗳️ Democratic Voting**: Vote on plot changes and story decisions
- **💰 Revenue Sharing**: Automatic distribution based on contribution percentages
- **⏰ Time-based Voting**: Proposals have voting deadlines (144 blocks ≈ 1 day)

## 🛠️ Usage

### Creating a Script

```clarity
(contract-call? .Script-Co-Creation-DApp create-script "My Amazing Script")
```

### Joining a Script

```clarity
(contract-call? .Script-Co-Creation-DApp join-script u0 u25)
```
*Note: Only the script creator can add contributors*

### Creating a Proposal

```clarity
(contract-call? .Script-Co-Creation-DApp create-proposal u0 "Change the ending to be more dramatic")
```

### Voting on Proposals

```clarity
(contract-call? .Script-Co-Creation-DApp vote-proposal u0 true)
```

### Adding Revenue

```clarity
(contract-call? .Script-Co-Creation-DApp add-revenue u0 u1000000)
```

### Withdrawing Revenue

```clarity
(contract-call? .Script-Co-Creation-DApp withdraw-revenue u0)
```

## 📊 Read-Only Functions

- `get-script`: Get script details
- `get-contributor`: Check contributor information
- `get-proposal`: View proposal details
- `get-vote`: Check how someone voted
- `get-script-id-nonce`: Get current script ID counter
- `get-proposal-id-nonce`: Get current proposal ID counter

## 🔧 Error Codes

- `u100`: Owner only operation
- `u101`: Not found
- `u102`: Unauthorized
- `u103`: Already exists
- `u104`: Invalid amount
- `u105`: Voting period ended
- `u106`: Already voted

## 🏃‍♂️ Getting Started

1. **Deploy the Contract**
   ```bash
   clarinet deployments apply -p testnet
   ```

2. **Create Your First Script**
   ```bash
   clarinet console
   ```

3. **Start Collaborating** 🎭
   - Add contributors with their revenue percentages
   - Create proposals for plot changes
   - Vote democratically on story decisions
   - Share revenue automatically

## 🎯 Core Workflow

1. **📜 Script Creation**: Writer creates a script (becomes 100% owner)
2. **👥 Add Contributors**: Creator adds other writers with specific percentages
3. **💡 Propose Changes**: Contributors submit plot change proposals
4. **🗳️ Vote**: All contributors vote on proposals within 144 blocks
5. **💸 Revenue Share**: Earnings are distributed based on contribution percentages

## 🔐 Security Features

- Only script creators can add contributors
- Only contributors can vote on proposals
- Time-locked voting prevents late manipulation
- Revenue is held in contract until withdrawal
- Automatic percentage-based distribution

## 🚀 Built With

- **Clarity Smart Contracts** on Stacks Blockchain
- **Clarinet** for development and testing
- **STX** for revenue sharing

---

*Ready to revolutionize collaborative storytelling? Deploy and start co-creating! 🎬✨*

# VoteChain 🗳️

A decentralized voting system built on Ethereum using Solidity and Hardhat, with a pure HTML/JS frontend powered by ethers.js.

---

## Overview

VoteChain implements a jury-based voting protocol on a local Ethereum blockchain:

1. The **admin** (contract deployer) registers candidates and participants.
2. The contract randomly selects **3 jury members** from the participant pool using an on-chain Fisher-Yates shuffle.
3. Each jury member receives **10 votes** to distribute freely among candidates.
4. The admin opens and closes the voting session.
5. Anyone can query the **winner** once voting ends.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Smart Contract | Solidity `^0.8.20` |
| Dev Framework | Hardhat (with `@nomicfoundation/hardhat-ethers`) |
| Frontend | Vanilla HTML/CSS/JS |
| Blockchain Library | ethers.js v6.7 |
| Local Network | Hardhat built-in node (`localhost:8545`) |

---

## Project Structure

```
votechain/
├── contracts/
│   └── VotingSystem.sol        # Main smart contract
├── frontend/
│   ├── index.html              # Single-page frontend (no build step)
│   └── contract-config.json    # Deployed contract address & network
├── artifacts/                  # Compiled contract artifacts (auto-generated)
├── cache/                      # Hardhat cache (auto-generated)
├── hardhat.config.js           # Hardhat configuration
└── package.json
```

---

## Smart Contract — `VotingSystem.sol`

### Roles

- **Admin** — the account that deployed the contract. Can add candidates/participants, select juries, open/close voting.
- **Jury** — one of 3 randomly selected participants. Can cast votes during an open voting session.

### Key Functions

| Function | Who | Description |
|---|---|---|
| `addCandidate(name)` | Admin | Register a candidate before voting starts |
| `addParticipant(addr)` | Admin | Add an address to the jury candidate pool |
| `selectJuries()` | Admin | Randomly pick 3 juries (Fisher-Yates shuffle) |
| `startVoting()` | Admin | Open the voting session |
| `vote(candidateId, votes)` | Jury | Cast 1–10 votes for a candidate |
| `endVoting()` | Admin | Close the session |
| `getWinner()` | Anyone | Returns winner ID, name, and vote count |
| `getAllCandidates()` | Anyone | Returns all candidates with their vote totals |
| `getJuryList()` | Anyone | Returns the 3 selected jury addresses |

### Events

- `CandidateAdded(uint id, string name)`
- `ParticipantAdded(address participant)`
- `JurySelected(address[3] selectedJuries)`
- `VoteCast(address jury, uint candidateId, uint votes)`
- `VotingStarted()`
- `VotingEnded()`

---

## Getting Started

### Prerequisites

- Node.js ≥ 18
- npm

### Installation

```bash
git clone https://github.com/<your-username>/votechain.git
cd votechain
npm install
```

### Compile the Contract

```bash
npx hardhat compile
```

### Start the Local Blockchain

```bash
npx hardhat node
```

This starts a local JSON-RPC server at `http://127.0.0.1:8545` and prints 20 funded test accounts. Keep this terminal open.

### Deploy the Contract

Open a second terminal:

```bash
npx hardhat run scripts/deploy.js --network localhost
```

> Copy the deployed contract address and update `frontend/contract-config.json`:
> ```json
> {
>   "contractAddress": "0x<your-deployed-address>",
>   "network": "localhost"
> }
> ```

### Run the Frontend

Open `frontend/index.html` directly in your browser. No build step required — ethers.js is loaded from a CDN.

Make sure MetaMask (or another injected wallet) is connected to `localhost:8545` (chain ID `31337`) using one of the Hardhat test accounts.

---

## Workflow Example

```
Admin  → addCandidate("Alice")
Admin  → addCandidate("Bob")
Admin  → addParticipant(addr1)
Admin  → addParticipant(addr2)
Admin  → addParticipant(addr3)
Admin  → selectJuries()          // randomly picks 3
Admin  → startVoting()

Jury1  → vote(1, 6)              // 6 votes for Alice
Jury1  → vote(2, 4)              // 4 votes for Bob
Jury2  → vote(1, 10)             // all votes for Alice
Jury3  → vote(2, 10)             // all votes for Bob

Admin  → endVoting()
Anyone → getWinner()             // → Alice, 16 votes
```

---

## Notes

- Jury selection uses `block.timestamp` and `block.prevrandao` as entropy sources. This is acceptable for a local demo but **not production-safe** — on a public chain these values can be influenced by block producers.
- The contract does not support ties: in case of equal vote counts, the candidate with the lower ID wins.
- The frontend reads the deployed address from `frontend/contract-config.json` at runtime.

---

## License

MIT

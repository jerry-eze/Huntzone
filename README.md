# Huntzone

## Overview

**Huntzone** is a decentralized puzzle-quest game built on the Stacks blockchain. It allows players to solve progressive challenges for STX rewards. Each phase of the quest is unlocked at specific block heights, with on-chain verification of submitted solutions through hash matching.

## Key Features

* **Progressive Challenges**: Sequential puzzles with unlock schedules and unique rewards.
* **On-Chain Verification**: Player solutions are validated via SHA256 hash comparisons.
* **Reward Distribution**: Automatic transfer of STX rewards to players who solve challenges.
* **Leader Tracking**: Records top solvers (champions) per phase.
* **Access Control**: Admin-controlled setup and management.

## Core Components

### Data Variables

* `admin-principal`: Contract administrator address.
* `challenge-status`: Boolean for active/inactive quest.
* `challenge-phase`: Current quest phase.
* `entry-fee`: STX required to join the game.
* `reward-pool`: Total STX available for rewards.

### Maps

* **`challenge-phases`**: Stores details for each phase (hint, solution hash, unlock block, reward, status).
* **`participant-progress`**: Tracks each player's progress (active phase, completed list, submission count).
* **`submission-records`**: Logs attempts and completion blocks per participant per phase.
* **`phase-champions`**: Keeps a list of top ten solvers for each phase.

### Error Codes

| Code | Description                         |
| ---- | ----------------------------------- |
| `u1` | Access denied                       |
| `u2` | Challenge inactive                  |
| `u3` | Wrong phase                         |
| `u4` | Phase already completed             |
| `u5` | Incorrect answer                    |
| `u6` | Schedule error (phase not unlocked) |
| `u7` | Insufficient balance                |

## Functions

### Admin Functions

* **`start-game`**: Activates the quest and resets game state.
* **`create-level (phase-number hint solution-hash activation-block phase-prize)`**: Adds a new challenge phase, setting its unlock block, hint, and prize.

### Player Functions

* **`join-game`**: Registers a player after transferring the entry fee to the admin.
* **`try-solution (phase-number submitted-hash)`**: Allows a player to submit a hashed answer. If correct, they receive the phase reward and progress to the next phase.

### Read-Only Functions

* **`view-level-clue (phase-number)`**: Displays the hint for a phase once its unlock block is reached.
* **`view-player-progress (user-address)`**: Returns a player’s current phase, completed phases, and solved count.
* **`view-level-winners (phase-number)`**: Lists top ten solvers for a phase.
* **`view-game-status`**: Returns current game state, prize pool, and entry fee.

## Access Control

* Only the admin (set at contract deployment) can start the game or create new levels.

## Gameplay Flow

1. **Admin** initializes the quest and defines puzzle phases.
2. **Players** pay the entry fee and join the quest.
3. Once a phase unlocks, players submit SHA256 hashes of their solutions.
4. Correct submissions reward players in STX and update their progress.
5. The contract records winners and tracks the leaderboard per phase.

## Notes

* Rewards are automatically distributed upon successful solution submission.
* Each phase unlocks at a predefined block height to maintain pacing.
* Player attempts, completions, and champions are all stored on-chain for transparency.

# Carpooling dApp

A Solidity smart-contract project for a decentralized carpooling platform, built and exported from [Remix IDE](https://remix.ethereum.org).

## Overview

This repository contains the smart-contract layer for a carpooling dApp — ride publishing, searching, and booking are expected to be coordinated on-chain via the contracts below. (Note: the repo doesn't currently include contract-level documentation, so this overview is based on file names and structure rather than confirmed function behavior — see the note at the bottom.)

## Tech Stack

- **Solidity** — smart contracts
- **TypeScript / JavaScript** — deployment and tooling support
- **Remix IDE** — development and testing environment

## Contracts

| File | Purpose |
|---|---|
| `CarpoolingContract.sol` | Core contract for the carpooling dApp |
| `DataBank.sol` | Supporting contract, likely handling shared data/state |
| `1_Storage.sol`, `2_Owner.sol`, `3_Ballot.sol` | Remix IDE default template contracts included in the export — not part of the core carpooling logic |

## Getting Started

Since this project was built in Remix IDE:

1. Open [Remix IDE](https://remix.ethereum.org)
2. Import the `.sol` files from this repository into a new Remix workspace
3. Compile `CarpoolingContract.sol` and `DataBank.sol` with the Solidity compiler (match the version pragma in each file)
4. Deploy to the Remix VM for local testing, or to a testnet (e.g. Sepolia) via an injected wallet provider
5. Interact with the deployed contract through Remix's **Deploy & Run Transactions** panel

## Related

This contract layer pairs with a plain HTML/JS/Web3.js frontend (login, ride publishing, ride search, booking management) in a companion repository.

## Status / Notes

This README was generated from the repository's file structure and commit history, not from in-code documentation — there's no existing description of what each contract function does. Worth adding before sharing this publicly:

- NatSpec comments on `CarpoolingContract.sol` and `DataBank.sol` describing each function
- A deployment guide for your target network
- A license

## License

_Not yet specified._

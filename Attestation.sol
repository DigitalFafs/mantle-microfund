// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
  Self-contained Attestation contract for demo:
  - Ownable built in (no external import)
  - createAttestation, verifyAttestation, getAttestation
  - basic input validation and events
*/

abstract contract OwnableMinimal {
    address public owner;
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    modifier onlyOwner() { require(msg.sender == owner, "Ownable: not owner"); _; }
    constructor() { owner = msg.sender; }
    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0), "Ownable: zero");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
}

contract Attestation is OwnableMinimal {
    struct Record {
        string metadataURI;
        bool verified;
        address creator;
        uint256 createdAt;
    }

    mapping(uint256 => Record) private records;

    event AttestationCreated(uint256 indexed invoiceID, string metadataURI, address indexed creator);
    event AttestationVerified(uint256 indexed invoiceID, address indexed verifier);

    /// Create a new attestation for an invoiceID. Only owner (platform) can call.
    function createAttestation(uint256 invoiceID, string calldata metadataURI) external onlyOwner {
        require(bytes(metadataURI).length > 0, "Attestation: empty metadata");
        require(bytes(records[invoiceID].metadataURI).length == 0, "Attestation: already exists");
        records[invoiceID] = Record({
            metadataURI: metadataURI,
            verified: false,
            creator: msg.sender,
            createdAt: block.timestamp
        });
        emit AttestationCreated(invoiceID, metadataURI, msg.sender);
    }

    /// Verify an existing attestation. Only owner can call.
    function verifyAttestation(uint256 invoiceID) external onlyOwner {
        require(bytes(records[invoiceID].metadataURI).length > 0, "Attestation: not found");
        require(!records[invoiceID].verified, "Attestation: already verified");
        records[invoiceID].verified = true;
        emit AttestationVerified(invoiceID, msg.sender);
    }

    /// View attestation details
    function getAttestation(uint256 invoiceID) external view returns (
        string memory metadataURI,
        bool verified,
        address creator,
        uint256 createdAt
    ) {
        Record storage r = records[invoiceID];
        return (r.metadataURI, r.verified, r.creator, r.createdAt);
    }

    /// Helper to check existence quickly
    function exists(uint256 invoiceID) external view returns (bool) {
        return bytes(records[invoiceID].metadataURI).length > 0;
    }
}

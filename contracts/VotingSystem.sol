// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
 * VotingSystem
 * Admin adds candidates & participants.
 * Randomly selects 3 juries.
 * Juries vote (each has 10 votes).
 * Admin ends vote + winner is calculated.
 */

contract VotingSystem {

    // -----------------------------------------
    //  ADMIN
    // -----------------------------------------

    // Address of the admin (contract deployer)
    address public admin;

    // -----------------------------------------
    //  STRUCT DEFINITIONS
    // -----------------------------------------

    // Candidate structure
    struct Candidate {
        uint id;            // Candidate ID
        string name;        // Candidate name
        uint voteCount;     // Number of received votes
        bool exists;        // Safety check
    }

    // Jury structure
    struct Jury {
        address addr;       // Jury address
        uint votesRemaining; // Jury starts with 10 votes
        bool exists;        // Used to verify if address is a jury
    }

    // -----------------------------------------
    //  STATE VARIABLES
    // -----------------------------------------

    uint public candidateCount; // Number of registered candidates

    mapping(uint => Candidate) public candidates;      // candidateId → Candidate
    mapping(address => Jury) public juries;            // address → Jury
    mapping(address => bool) public participants;      // list of potential juries

    address[] public participantList; // All participants
    address[] public juryList;        // 3 selected juries

    // Voting stages
    bool public jurySelected;
    bool public votingOpen;
    bool public votingEnded;

    // -----------------------------------------
    //  EVENTS
    // -----------------------------------------

    event CandidateAdded(uint id, string name);
    event ParticipantAdded(address participant);
    event JurySelected(address[3] selectedJuries);
    event VoteCast(address jury, uint candidateId, uint votes);
    event VotingStarted();
    event VotingEnded();

    // -----------------------------------------
    //  MODIFIERS
    // -----------------------------------------

    // Only admin can call
    modifier onlyAdmin() {
        require(msg.sender == admin, "Access denied: admin only");
        _;
    }

    // Only jury members can call
    modifier onlyJury() {
        require(juries[msg.sender].exists, "Only jury members can vote");
        _;
    }

    // Vote must be open
    modifier votingIsOpen() {
        require(votingOpen, "Voting is not open");
        _;
    }

    // -----------------------------------------
    //  CONSTRUCTOR
    // -----------------------------------------

    constructor() {
        admin = msg.sender;    // Deployer = admin
        jurySelected = false;
        votingOpen = false;
        votingEnded = false;
    }

    // -----------------------------------------
    //  ADMIN FUNCTIONS
    // -----------------------------------------

    // Add a new candidate (admin only)
    function addCandidate(string memory _name) public onlyAdmin {
        require(!votingOpen, "Cannot add candidates during voting");
        require(!votingEnded, "Voting already ended");

        candidateCount++;

        candidates[candidateCount] = Candidate(
            candidateCount,
            _name,
            0,
            true
        );

        emit CandidateAdded(candidateCount, _name);
    }

    // Add a participant who may become jury (admin only)
    function addParticipant(address _participant) public onlyAdmin {
        require(!jurySelected, "Juries already selected");
        require(!participants[_participant], "Participant already added");
        require(_participant != admin, "Admin cannot be a participant");

        participants[_participant] = true;
        participantList.push(_participant);

        emit ParticipantAdded(_participant);
    }

    // Randomly select 3 juries from participants
    function selectJuries() public onlyAdmin {
        require(!jurySelected, "Juries already selected");
        require(participantList.length >= 3, "At least 3 participants required");

        // Local copy for shuffling
        address[] memory available = participantList;
        uint len = available.length;

        // Fisher-Yates shuffle
        for (uint i = len - 1; i > 0; i--) {
            uint j = uint(
                keccak256(
                    abi.encodePacked(block.timestamp, block.prevrandao, i)
                )
            ) % (i + 1);

            // Swap
            address temp = available[i];
            available[i] = available[j];
            available[j] = temp;
        }

        // Select first 3 juries
        address[3] memory selected;
        for (uint k = 0; k < 3; k++) {
            selected[k] = available[k];

            juries[available[k]] = Jury({
                addr: available[k],
                votesRemaining: 10, // Each jury receives 10 votes
                exists: true
            });

            juryList.push(available[k]);
        }

        jurySelected = true;
        emit JurySelected(selected);
    }

    // Start the voting session
    function startVoting() public onlyAdmin {
        require(jurySelected, "Select juries first");
        require(candidateCount > 0, "No candidates available");
        require(!votingOpen, "Voting already open");
        require(!votingEnded, "Voting already ended");

        votingOpen = true;
        emit VotingStarted();
    }

    // -----------------------------------------
    //  JURY VOTING
    // -----------------------------------------

    // Jury votes for a candidate
    function vote(uint _candidateId, uint _votes) 
        public 
        onlyJury 
        votingIsOpen 
    {
        require(candidates[_candidateId].exists, "Candidate does not exist");
        require(_votes > 0, "Votes must be > 0");
        require(
            juries[msg.sender].votesRemaining >= _votes,
            "Not enough votes left"
        );

        // Deduct votes from jury
        juries[msg.sender].votesRemaining -= _votes;

        // Add votes to candidate
        candidates[_candidateId].voteCount += _votes;

        emit VoteCast(msg.sender, _candidateId, _votes);
    }

    // -----------------------------------------
    //  END VOTING
    // -----------------------------------------

    // End the voting session (admin only)
    function endVoting() public onlyAdmin {
        require(votingOpen, "Voting is not open");

        votingOpen = false;
        votingEnded = true;

        emit VotingEnded();
    }

    // -----------------------------------------
    //  READ FUNCTIONS
    // -----------------------------------------

    // Get candidate info
    function getCandidate(uint _id) 
        public 
        view 
        returns (uint, string memory, uint) 
    {
        require(candidates[_id].exists, "Candidate does not exist");
        Candidate memory c = candidates[_id];
        return (c.id, c.name, c.voteCount);
    }

    // Get remaining votes of a jury
    function getJuryVotesRemaining(address _jury) 
        public 
        view 
        returns (uint) 
    {
        require(juries[_jury].exists, "Jury does not exist");
        return juries[_jury].votesRemaining;
    }

    // Find winner after voting ends
    function getWinner() 
        public 
        view 
        returns (uint, string memory, uint) 
    {
        require(votingEnded, "Voting not ended yet");
        require(candidateCount > 0, "No candidates registered");

        uint winnerId = 1;
        uint maxVotes = candidates[1].voteCount;

        for (uint i = 2; i <= candidateCount; i++) {
            if (candidates[i].voteCount > maxVotes) {
                maxVotes = candidates[i].voteCount;
                winnerId = i;
            }
        }

        return (
            winnerId,
            candidates[winnerId].name,
            candidates[winnerId].voteCount
        );
    }

    // Count participants
    function getParticipantCount() public view returns (uint) {
        return participantList.length;
    }

    // Get list of selected juries
    function getJuryList() public view returns (address[] memory) {
        return juryList;
    }

    // Return all candidates (IDs, names, votes)
    function getAllCandidates() 
        public 
        view 
        returns (uint[] memory, string[] memory, uint[] memory) 
    {
        uint[] memory ids = new uint[](candidateCount);
        string[] memory names = new string[](candidateCount);
        uint[] memory votes = new uint[](candidateCount);

        for (uint i = 1; i <= candidateCount; i++) {
            ids[i - 1] = candidates[i].id;
            names[i - 1] = candidates[i].name;
            votes[i - 1] = candidates[i].voteCount;
        }

        return (ids, names, votes);
    }
}
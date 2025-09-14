// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.8.2 <0.9.0;

import "./DataBank.sol";

/// @title CarPoolingContract
/// @notice Full-featured carpooling contract: register, add rides, search, booking, escrow, withdraw
contract CarPoolingContract {
    // --- Storage ---
    mapping(uint => RegiterUsers) public registerUsersList; // userIndex -> RegiterUsers
    mapping(address => uint) public userIdByAddress; // address -> userIndex (1-based)
    uint public userindex; // increments on registration (1-based)

    mapping(uint => PublishRide) public publishRideByKey; // rideKey -> PublishRide
    uint[] public allRideKeys; // for iteration / listing
    mapping(address => uint[]) public ridesByDriver; // driver -> rideKeys
    uint public rideKeyCounter; // generator for rideKey (starts 1)

    mapping(uint => RideBooking) public bookingByKey; // bookingKey -> RideBooking
    uint[] public allBookingKeys;
    mapping(address => uint[]) public bookingsByPassenger; // passenger -> bookingKeys
    uint public bookingKeyCounter; // generator for bookingKey (starts 1)

    mapping(uint => uint) public rideEscrow; // rideKey -> wei held in escrow

    // --- Events ---
    event UserRegistered(address indexed user, uint indexed userIndex);
    event RideAdded(uint indexed rideKey, address indexed driver);
    event RideActivated(uint indexed rideKey);
    event RideCancelled(uint indexed rideKey);
    event RideBooked(uint indexed bookingKey, uint indexed rideKey, address indexed passenger, uint seats, uint amount);
    event BookingStatusUpdated(uint indexed bookingKey, bool status);
    event BookingPaymentUpdated(uint indexed bookingKey, bool status);
    event DriverWithdrawn(uint indexed rideKey, address indexed driver, uint amount);

    // --- Constructor ---
    constructor() {
        userindex = 0;
        rideKeyCounter = 1;
        bookingKeyCounter = 1;
    }

    // =====================================================
    // User: register / login / getUserDetails
    // =====================================================

    /// @notice Register user. Uses msg.sender as the account.
    function RegisterUserAccount(string calldata username, string calldata phonenumber, string calldata email) external {
        require(userIdByAddress[msg.sender] == 0, "Already registered");
        userindex++;
        registerUsersList[userindex] = RegiterUsers(msg.sender, 0, username, phonenumber, email);
        userIdByAddress[msg.sender] = userindex;
        emit UserRegistered(msg.sender, userindex);
    }

    /// @notice loginPanel returns username and status (1 if found)
    function loginPanel(address hashcode) external view returns (string memory, uint) {
        uint uid = userIdByAddress[hashcode];
        if (uid == 0) return ("Not Found", 0);
        RegiterUsers storage u = registerUsersList[uid];
        return (u.username, 1);
    }

    /// @notice Get user details by address
    function getUserDetails(address hashcode) external view returns (string memory, string memory, string memory) {
        uint uid = userIdByAddress[hashcode];
        if (uid == 0) return ("Not Found", "Not Found", "Not Found");
        RegiterUsers storage u = registerUsersList[uid];
        return (u.username, u.contactnumber, u.emailid);
    }

    // =====================================================
    // Ride: Add / activate / cancel / view / search / lists
    // =====================================================

    /// @notice Add a new ride. msg.sender must be registered.
    function AddRide(
        string calldata headingfrom,
        string calldata headingto,
        string calldata ridingdate,
        string calldata ridingtime,
        uint rideamount, // per-seat price in wei
        uint nop,        // number of seats
        string calldata vtype
    ) external {
        require(userIdByAddress[msg.sender] != 0, "Register first");
        require(nop > 0, "Seats must be > 0");

        uint rk = rideKeyCounter;
        publishRideByKey[rk] = PublishRide({
            rideKey: rk,
            hashcodeaddress: msg.sender,
            headingfrom: headingfrom,
            headingto: headingto,
            ridingdate: ridingdate,
            ridingtime: ridingtime,
            rideamount: rideamount,
            nop: nop,
            nopstatus: 0,
            vtype: vtype,
            isRideBookingDone: false,
            isRideOver: false,
            rideStatus: true
        });

        allRideKeys.push(rk);
        ridesByDriver[msg.sender].push(rk);

        emit RideAdded(rk, msg.sender);
        rideKeyCounter++;
    }

    /// @notice Activate a ride (only driver)
    function activateRide(uint argRideKey) external {
        require(_existsRide(argRideKey), "Invalid ride");
        PublishRide storage p = publishRideByKey[argRideKey];
        require(p.hashcodeaddress == msg.sender, "Only driver allowed");
        p.rideStatus = true;
        emit RideActivated(argRideKey);
    }

    /// @notice Cancel a ride (only driver)
    function cancelRide(uint argRideKey) external {
        require(_existsRide(argRideKey), "Invalid ride");
        PublishRide storage p = publishRideByKey[argRideKey];
        require(p.hashcodeaddress == msg.sender, "Only driver allowed");
        p.rideStatus = false;
        emit RideCancelled(argRideKey);
    }

    /// @notice searchView - returns ride details (same return signature as yours)
    function searchView(uint argRideKey) external view returns (
        address, string memory, string memory, string memory, string memory,
        uint, uint, uint, string memory, bool, bool, bool
    ) {
        require(_existsRide(argRideKey), "Invalid ride");
        PublishRide storage r = publishRideByKey[argRideKey];
        return (
            r.hashcodeaddress,
            r.headingfrom,
            r.headingto,
            r.ridingdate,
            r.ridingtime,
            r.rideamount,
            r.nop,
            r.nopstatus,
            r.vtype,
            r.isRideBookingDone,
            r.isRideOver,
            r.rideStatus
        );
    }

    /// @notice searchByLocation (headingfrom OR headingto), excludes caller's own rides if phashcode passed
    function searchByLocation(address phashcode, string calldata headingfrom, string calldata headingto) external view returns (PublishRide[] memory, uint) {
        uint count = 0;
        for (uint i = 0; i < allRideKeys.length; i++) {
            PublishRide storage r = publishRideByKey[allRideKeys[i]];
            if (!r.rideStatus) continue;
            if (r.hashcodeaddress == phashcode) continue;
            if (_matchesLocation(r, headingfrom, headingto)) count++;
        }
        PublishRide[] memory result = new PublishRide[](count);
        uint idx = 0;
        for (uint i = 0; i < allRideKeys.length; i++) {
            PublishRide storage r = publishRideByKey[allRideKeys[i]];
            if (!r.rideStatus) continue;
            if (r.hashcodeaddress == phashcode) continue;
            if (_matchesLocation(r, headingfrom, headingto)) {
                result[idx] = r;
                idx++;
            }
        }
        return (result, count);
    }

    /// @notice getMyRides - rides posted by driver
    function getMyRides(address hashcode) external view returns (PublishRide[] memory, uint) {
        uint[] storage ids = ridesByDriver[hashcode];
        PublishRide[] memory res = new PublishRide[](ids.length);
        for (uint i = 0; i < ids.length; i++) {
            res[i] = publishRideByKey[ids[i]];
        }
        return (res, ids.length);
    }

    /// @notice getPassengerRides - all active rides not posted by given address
    function getPassengerRides(address hashcode) external view returns (PublishRide[] memory, uint) {
        uint count = 0;
        for (uint i = 0; i < allRideKeys.length; i++) {
            PublishRide storage r = publishRideByKey[allRideKeys[i]];
            if (!r.rideStatus) continue;
            if (r.hashcodeaddress != hashcode) count++;
        }
        PublishRide[] memory res = new PublishRide[](count);
        uint idx = 0;
        for (uint i = 0; i < allRideKeys.length; i++) {
            PublishRide storage r = publishRideByKey[allRideKeys[i]];
            if (!r.rideStatus) continue;
            if (r.hashcodeaddress != hashcode) {
                res[idx] = r;
                idx++;
            }
        }
        return (res, count);
    }

    // =====================================================
    // Booking & Payments (escrow)
    // =====================================================

    /// @notice MapRideBooking - payable. Passenger pays exact amount at booking time.
    /// @param rideno rideKey
    /// @param nop seats to book
    function MapRideBooking(uint rideno, uint nop) external payable {
        require(_existsRide(rideno), "Invalid ride");
        require(nop > 0, "Seats > 0");
        PublishRide storage p = publishRideByKey[rideno];
        require(p.rideStatus, "Ride not active");
        uint available = p.nop - p.nopstatus;
        require(available >= nop, "Not enough seats");

        uint expected = p.rideamount * nop;
        require(msg.value == expected, "Send exact amount");

        // update ride
        p.nopstatus += nop;
        if (p.nopstatus == p.nop) p.isRideBookingDone = true;

        // create booking
        uint bk = bookingKeyCounter;
        bookingByKey[bk] = RideBooking({
            rideBookingKey: bk,
            rideKey: rideno,
            bookedbypassenger: msg.sender,
            travelnop: nop,
            paidamount: msg.value,
            bookingstatus: false,
            paymentstatus: true
        });

        allBookingKeys.push(bk);
        bookingsByPassenger[msg.sender].push(bk);
        rideEscrow[rideno] += msg.value;

        emit RideBooked(bk, rideno, msg.sender, nop, msg.value);
        bookingKeyCounter++;
    }

    /// @notice RideNOPStatus - check if seats available
    function RideNOPStatus(uint rideno, uint nop) external view returns (bool) {
        if (!_existsRide(rideno)) return false;
        PublishRide storage p = publishRideByKey[rideno];
        if (!p.rideStatus) return false;
        uint diff = p.nop - p.nopstatus;
        return diff >= nop;
    }

    /// @notice Update booking status (accept/reject) by driver only.
    /// If rejected, refunds passenger automatically.
    /// action == 1 => accept; else reject
    function rideBookingStatusUpdate(uint rbid, uint action) external {
        require(_existsBooking(rbid), "Invalid booking");
        RideBooking storage rb = bookingByKey[rbid];
        PublishRide storage p = publishRideByKey[rb.rideKey];
        require(msg.sender == p.hashcodeaddress, "Only driver");

        if (action == 1) {
            rb.bookingstatus = true;
        } else {
            // reject and refund if paid
            rb.bookingstatus = false;
            if (rb.paymentstatus && rb.paidamount > 0) {
                uint amt = rb.paidamount;
                rb.paidamount = 0;
                rb.paymentstatus = false;
                // reduce escrow
                if (rideEscrow[rb.rideKey] >= amt) rideEscrow[rb.rideKey] -= amt;
                (bool sent, ) = payable(rb.bookedbypassenger).call{value: amt}("");
                require(sent, "Refund failed");
            }
        }
        emit BookingStatusUpdated(rbid, rb.bookingstatus);
    }

    /// @notice ridepaymentupdates - driver marks payment processed/off-chain bookkeeping
    /// Only driver of the ride can call
    function ridepaymentupdates(uint rbid) external {
        require(_existsBooking(rbid), "Invalid booking");
        RideBooking storage rb = bookingByKey[rbid];
        PublishRide storage p = publishRideByKey[rb.rideKey];
        require(msg.sender == p.hashcodeaddress, "Only driver");
        require(rb.paymentstatus == true, "No on-chain payment");
        emit BookingPaymentUpdated(rbid, true);
    }

    /// @notice withdrawRideEarnings - driver withdraws escrow for their ride
    function withdrawRideEarnings(uint rideno) external {
        require(_existsRide(rideno), "Invalid ride");
        PublishRide storage p = publishRideByKey[rideno];
        require(msg.sender == p.hashcodeaddress, "Only driver");
        uint amt = rideEscrow[rideno];
        require(amt > 0, "No funds");
        rideEscrow[rideno] = 0;
        (bool sent, ) = payable(msg.sender).call{value: amt}("");
        require(sent, "Withdraw failed");
        emit DriverWithdrawn(rideno, msg.sender, amt);
    }

    // =====================================================
    // Bookings / Listing helpers
    // =====================================================

    /// @notice getPassengerBookedRides returns passenger's bookings joined with ride details
    function getPassengerBookedRides(address phashcode) external view returns (PublishRideBookingList[] memory, uint) {
        uint[] storage ids = bookingsByPassenger[phashcode];
        PublishRideBookingList[] memory res = new PublishRideBookingList[](ids.length);
        for (uint i = 0; i < ids.length; i++) {
            uint bk = ids[i];
            RideBooking storage rb = bookingByKey[bk];
            PublishRide storage pr = publishRideByKey[rb.rideKey];
            res[i] = PublishRideBookingList({
                rideKey: pr.rideKey,
                hashcodeaddress: pr.hashcodeaddress,
                headingfrom: pr.headingfrom,
                headingto: pr.headingto,
                ridingdate: pr.ridingdate,
                ridingtime: pr.ridingtime,
                rideamount: pr.rideamount,
                nop: pr.nop,
                nopstatus: pr.nopstatus,
                vtype: pr.vtype,
                isRideBookingDone: pr.isRideBookingDone,
                isRideOver: pr.isRideOver,
                rideStatus: pr.rideStatus,
                rideBookingKey: rb.rideBookingKey,
                bookedbypassenger: rb.bookedbypassenger,
                travelnop: rb.travelnop,
                paidamount: rb.paidamount,
                bookingstatus: rb.bookingstatus,
                paymentstatus: rb.paymentstatus
            });
        }
        return (res, ids.length);
    }

    /// @notice getDriverBookedRides returns bookings for rides owned by driver
    function getDriverBookedRides(address dhashcode) external view returns (PublishRideBookingList[] memory, uint) {
        // count total bookings for driver's rides
        uint total = 0;
        for (uint i = 0; i < allBookingKeys.length; i++) {
            RideBooking storage rb = bookingByKey[allBookingKeys[i]];
            PublishRide storage pr = publishRideByKey[rb.rideKey];
            if (pr.hashcodeaddress == dhashcode) total++;
        }
        PublishRideBookingList[] memory res = new PublishRideBookingList[](total);
        uint pos = 0;
        for (uint i = 0; i < allBookingKeys.length; i++) {
            RideBooking storage rb = bookingByKey[allBookingKeys[i]];
            PublishRide storage pr = publishRideByKey[rb.rideKey];
            if (pr.hashcodeaddress == dhashcode) {
                res[pos] = PublishRideBookingList({
                    rideKey: pr.rideKey,
                    hashcodeaddress: pr.hashcodeaddress,
                    headingfrom: pr.headingfrom,
                    headingto: pr.headingto,
                    ridingdate: pr.ridingdate,
                    ridingtime: pr.ridingtime,
                    rideamount: pr.rideamount,
                    nop: pr.nop,
                    nopstatus: pr.nopstatus,
                    vtype: pr.vtype,
                    isRideBookingDone: pr.isRideBookingDone,
                    isRideOver: pr.isRideOver,
                    rideStatus: pr.rideStatus,
                    rideBookingKey: rb.rideBookingKey,
                    bookedbypassenger: rb.bookedbypassenger,
                    travelnop: rb.travelnop,
                    paidamount: rb.paidamount,
                    bookingstatus: rb.bookingstatus,
                    paymentstatus: rb.paymentstatus
                });
                pos++;
            }
        }
        return (res, total);
    }

    // =====================================================
    // Internal helpers
    // =====================================================

    function _existsRide(uint rk) internal view returns (bool) {
        return publishRideByKey[rk].rideKey == rk && rk != 0;
    }

    function _existsBooking(uint bk) internal view returns (bool) {
        return bookingByKey[bk].rideBookingKey == bk && bk != 0;
    }

    function _matchesLocation(PublishRide storage r, string calldata from, string calldata to) internal view returns (bool) {
        bytes32 a = keccak256(abi.encodePacked(r.headingfrom));
        bytes32 b = keccak256(abi.encodePacked(from));
        bytes32 c = keccak256(abi.encodePacked(r.headingto));
        bytes32 d = keccak256(abi.encodePacked(to));
        return (a == b || c == d);
    }

    // =====================================================
    // Read helpers (counts)
    // =====================================================
    function getTotalRides() external view returns (uint) { return allRideKeys.length; }
    function getTotalBookings() external view returns (uint) { return allBookingKeys.length; }
}

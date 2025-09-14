// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.8.2 <0.9.0;

/// @notice Shared struct definitions used by CarPoolingContract

struct RegiterUsers {
    address hashcodeaddress;
    uint amountbalance;
    string username;
    string contactnumber;
    string emailid;
}

struct PublishRide {
    uint rideKey; // primary Key (user-facing id)
    address hashcodeaddress; // driver address
    string headingfrom;
    string headingto;
    string ridingdate;
    string ridingtime;
    uint rideamount; // per-seat price in wei
    uint nop;        // total seats
    uint nopstatus;  // seats booked so far
    string vtype;
    bool isRideBookingDone;
    bool isRideOver;
    bool rideStatus; // active/cancelled
}

struct RideBooking {
    uint rideBookingKey; // primary Key
    uint rideKey;        // foreign key to PublishRide.rideKey
    address bookedbypassenger;
    uint travelnop;      // seats booked
    uint paidamount;     // amount paid in wei
    bool bookingstatus;  // accepted/confirmed by driver
    bool paymentstatus;  // true if paid
}

struct PublishRideBookingList {
    // ride data
    uint rideKey;
    address hashcodeaddress;
    string headingfrom;
    string headingto;
    string ridingdate;
    string ridingtime;
    uint rideamount;
    uint nop;
    uint nopstatus;
    string vtype;
    bool isRideBookingDone;
    bool isRideOver;
    bool rideStatus;
    // booking data
    uint rideBookingKey;
    address bookedbypassenger;
    uint travelnop;
    uint paidamount;
    bool bookingstatus;
    bool paymentstatus;
}

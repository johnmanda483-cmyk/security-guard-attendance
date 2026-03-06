
## Overview

The Security Guard Attendance Verification system leverages blockchain technology to create an immutable ledger of security personnel presence at assigned posts. Each attendance record includes precise GPS coordinates, timestamps, and cryptographic verification to prevent fraud and ensure accurate shift tracking.

## Core Features

### Attendance Recording
- Guards record their presence at designated checkpoints
- GPS coordinates (latitude/longitude) stored with each check-in
- Block height and timestamp captured automatically
- Immutable record creation prevents tampering

### Location Management
- Administrators define authorized checkpoint locations
- Configurable tolerance radius for GPS verification
- Multiple checkpoints per security site
- Location activation/deactivation controls

### Shift Management
- Schedule creation with start/end times
- Guard assignment to specific shifts
- Multi-checkpoint patrol routes
- Shift status tracking (active/completed/cancelled)

### Verification & Reporting
- Real-time attendance verification
- Historical attendance queries
- Location-based attendance summaries
- Guard performance analytics

## Smart Contract Architecture

### Data Structures

**Checkpoint Locations**
- Location identifier
- GPS coordinates (latitude/longitude stored as integers for precision)
- Tolerance radius in meters
- Active status flag
- Creation timestamp

**Attendance Records**
- Unique record identifier
- Guard principal address
- Checkpoint location reference
- Recorded GPS coordinates
- Block height at check-in
- Timestamp
- Verification status

**Shift Schedules**
- Shift identifier
- Assigned guard
- Required checkpoints list
- Scheduled start/end times
- Actual start/end times
- Completion status

### Access Control

**Administrator Functions**
- Add/modify checkpoint locations
- Activate/deactivate checkpoints
- Create shift schedules
- Assign guards to shifts
- Emergency override capabilities

**Guard Functions**
- Record attendance at checkpoints
- Start/end shift marking
- View assigned shifts
- Query personal attendance history

**Public Read Functions**
- Verify attendance records
- Query checkpoint information
- View shift schedules
- Generate attendance reports

## Security Features

### GPS Verification
- Coordinates validated against checkpoint parameters
- Distance calculation using blockchain logic
- Tolerance radius prevents false rejections
- Coordinate precision maintained using integer arithmetic

### Tamper Prevention
- All records immutable once created
- Block height provides temporal proof
- Principal-based authentication
- No deletion or modification of historical data

### Access Management
- Role-based permissions (admin vs guard)
- Guard can only create their own records
- Administrators cannot forge guard check-ins
- Public read access for transparency

## Use Cases

### Private Security Companies
- Monitor guard patrol routes
- Verify contract compliance
- Generate client reports
- Payroll verification

### Corporate Security
- Employee safety checks
- Building access verification
- Emergency response validation
- Compliance documentation

### Government Facilities
- High-security checkpoint monitoring
- Audit trail generation
- Personnel accountability
- Incident response tracking

### Event Security
- Temporary checkpoint deployment
- Large-scale event coverage
- Real-time personnel tracking
- Post-event reporting

## Technical Specifications

### GPS Coordinate Storage
Coordinates stored as integers multiplied by 1,000,000 to preserve 6 decimal places of precision:
- Latitude range: -90° to +90° (stored as -90000000 to +90000000)
- Longitude range: -180° to +180° (stored as -180000000 to +180000000)
- Precision: Approximately 0.11 meters at equator

### Distance Calculation
Simplified distance formula for checkpoint verification:
- Euclidean distance approximation for short ranges
- Tolerance radius configurable per checkpoint
- Suitable for typical security post verification (10-50 meter radius)

### Timestamp Management
- Block height used as primary temporal reference
- Ensures chronological ordering
- Prevents backdating of records
- Blockchain-native time proof

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain node access
- GPS-enabled mobile application (separate implementation)

### Installation

```bash
clarinet new security-guard-attendance
cd security-guard-attendance
clarinet contract new attendance-tracker
```

### Configuration

Edit `Clarinet.toml` to configure network settings and contract deployment parameters.

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
clarinet deploy
```

## Data Privacy Considerations

While blockchain provides transparency, this system respects privacy by:
- Not storing personally identifiable information on-chain
- Using principal addresses as pseudonymous identifiers
- Allowing off-chain linkage to HR systems
- GPS coordinates limited to authorized checkpoint areas

## Future Enhancements

- Biometric verification integration
- Photo capture with IPFS storage
- Real-time alert system for missed check-ins
- Mobile application development
- Advanced analytics dashboard
- Integration with payroll systems

## License

This smart contract is provided as-is for security attendance verification purposes.

## Support

For questions or issues, refer to the Clarity documentation and Clarinet guides.

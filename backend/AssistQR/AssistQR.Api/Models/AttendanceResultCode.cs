namespace AssistQR.Api.Models;

public enum AttendanceResultCode
{
    Registered,
    InvalidQr,
    QrExpired,
    QrInactive,
    ClassClosed,
    ClassNotOpen,
    SubjectInactive,
    StudentInactive,
    NotEnrolled,
    OutsideClassTime,
    OutsideRadius,
    AlreadyRegistered
}

public enum StudentAttendanceEligibility
{
    Eligible,
    StudentInactive,
    NotEnrolled
}

public enum AttendanceInsertResult
{
    Registered,
    AlreadyRegistered
}

namespace AssistQR.Api.DTOs.Attendance;

public sealed class TeacherClassAttendanceItemResponse
{
    public int AttendanceId { get; init; }
    public int StudentId { get; init; }
    public string FirstName { get; init; } = string.Empty;
    public string LastName { get; init; } = string.Empty;
    public DateTime RegisteredAt { get; init; }
    public decimal DistanceMeters { get; init; }
}

namespace AssistQR.Api.DTOs.Attendance;

public sealed class StudentAttendanceHistoryItemResponse
{
    public int AttendanceId { get; init; }
    public int ClassSessionId { get; init; }
    public int SubjectId { get; init; }
    public string SubjectName { get; init; } = string.Empty;
    public DateOnly SessionDate { get; init; }
    public TimeOnly StartTime { get; init; }
    public TimeOnly EndTime { get; init; }
    public DateTime RegisteredAt { get; init; }
    public decimal DistanceMeters { get; init; }
}

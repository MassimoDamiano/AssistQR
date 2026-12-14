namespace AssistQR.Api.Models;

public sealed class EnrollmentSubject
{
    public int SubjectId { get; init; }
    public string Name { get; init; } = string.Empty;
    public string? Description { get; init; }
    public int TeacherId { get; init; }
    public string TeacherFirstName { get; init; } = string.Empty;
    public string TeacherLastName { get; init; } = string.Empty;
}

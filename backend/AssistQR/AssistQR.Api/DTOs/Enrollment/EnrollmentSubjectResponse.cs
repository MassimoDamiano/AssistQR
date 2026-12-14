namespace AssistQR.Api.DTOs.Enrollment;

public sealed class EnrollmentSubjectResponse
{
    public int SubjectId { get; init; }
    public string Name { get; init; } = string.Empty;
    public string? Description { get; init; }
    public int TeacherId { get; init; }
    public string TeacherName { get; init; } = string.Empty;
}

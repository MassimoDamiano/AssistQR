using AssistQR.Api.DTOs.Enrollment;
using AssistQR.Api.Models;

namespace AssistQR.Api.Services.Interfaces;

public interface IEnrollmentService
{
    Task<IReadOnlyList<EnrollmentSubjectResponse>> GetAvailableSubjectsAsync(int studentId, CancellationToken cancellationToken);
    Task<IReadOnlyList<EnrollmentSubjectResponse>> GetMySubjectsAsync(int studentId, CancellationToken cancellationToken);
    Task<EnrollmentResult> EnrollAsync(int studentId, int subjectId, CancellationToken cancellationToken);
}

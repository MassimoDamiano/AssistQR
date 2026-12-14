using AssistQR.Api.Models;

namespace AssistQR.Api.Repositories.Interfaces;

public interface IEnrollmentRepository
{
    Task<IReadOnlyList<EnrollmentSubject>> GetAvailableSubjectsAsync(int studentId, CancellationToken cancellationToken);
    Task<IReadOnlyList<EnrollmentSubject>> GetStudentSubjectsAsync(int studentId, CancellationToken cancellationToken);
    Task<EnrollmentResult> EnrollAsync(int studentId, int subjectId, CancellationToken cancellationToken);
}

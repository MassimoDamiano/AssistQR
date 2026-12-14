using AssistQR.Api.DTOs.Enrollment;
using AssistQR.Api.Models;
using AssistQR.Api.Repositories.Interfaces;
using AssistQR.Api.Services.Interfaces;

namespace AssistQR.Api.Services;

public sealed class EnrollmentService : IEnrollmentService
{
    private readonly IEnrollmentRepository _enrollmentRepository;

    public EnrollmentService(IEnrollmentRepository enrollmentRepository)
    {
        _enrollmentRepository = enrollmentRepository;
    }

    public async Task<IReadOnlyList<EnrollmentSubjectResponse>> GetAvailableSubjectsAsync(int studentId, CancellationToken cancellationToken)
    {
        ValidateStudentId(studentId);
        var subjects = await _enrollmentRepository.GetAvailableSubjectsAsync(studentId, cancellationToken);
        return subjects.Select(ToResponse).ToList();
    }

    public async Task<IReadOnlyList<EnrollmentSubjectResponse>> GetMySubjectsAsync(int studentId, CancellationToken cancellationToken)
    {
        ValidateStudentId(studentId);
        var subjects = await _enrollmentRepository.GetStudentSubjectsAsync(studentId, cancellationToken);
        return subjects.Select(ToResponse).ToList();
    }

    public async Task<EnrollmentResult> EnrollAsync(int studentId, int subjectId, CancellationToken cancellationToken)
    {
        ValidateStudentId(studentId);
        if (subjectId <= 0)
        {
            throw new ArgumentOutOfRangeException(nameof(subjectId), "Subject ID must be greater than zero.");
        }

        return await _enrollmentRepository.EnrollAsync(studentId, subjectId, cancellationToken);
    }

    private static void ValidateStudentId(int studentId)
    {
        if (studentId <= 0)
        {
            throw new ArgumentOutOfRangeException(nameof(studentId), "Student ID must be greater than zero.");
        }
    }

    private static EnrollmentSubjectResponse ToResponse(EnrollmentSubject subject) => new()
    {
        SubjectId = subject.SubjectId,
        Name = subject.Name,
        Description = subject.Description,
        TeacherId = subject.TeacherId,
        TeacherName = $"{subject.TeacherFirstName} {subject.TeacherLastName}".Trim()
    };
}

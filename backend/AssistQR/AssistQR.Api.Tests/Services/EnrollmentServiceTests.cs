using AssistQR.Api.DTOs.Enrollment;
using AssistQR.Api.Models;
using AssistQR.Api.Repositories.Interfaces;
using AssistQR.Api.Services;

namespace AssistQR.Api.Tests.Services;

public class EnrollmentServiceTests
{
    private sealed class FakeEnrollmentRepository : IEnrollmentRepository
    {
        public IReadOnlyList<EnrollmentSubject> AvailableSubjects { get; init; } = [];
        public IReadOnlyList<EnrollmentSubject> StudentSubjects { get; init; } = [];
        public EnrollmentResult Result { get; init; } = EnrollmentResult.Created;
        public int ReceivedStudentId { get; private set; }
        public int ReceivedSubjectId { get; private set; }

        public Task<IReadOnlyList<EnrollmentSubject>> GetAvailableSubjectsAsync(int studentId, CancellationToken cancellationToken)
        {
            ReceivedStudentId = studentId;
            return Task.FromResult(AvailableSubjects);
        }

        public Task<IReadOnlyList<EnrollmentSubject>> GetStudentSubjectsAsync(int studentId, CancellationToken cancellationToken)
        {
            ReceivedStudentId = studentId;
            return Task.FromResult(StudentSubjects);
        }

        public Task<EnrollmentResult> EnrollAsync(int studentId, int subjectId, CancellationToken cancellationToken)
        {
            ReceivedStudentId = studentId;
            ReceivedSubjectId = subjectId;
            return Task.FromResult(Result);
        }
    }

    [Fact]
    public async Task GetAvailableSubjectsAsync_MapsSubjectAndTeacherName()
    {
        var repository = new FakeEnrollmentRepository
        {
            AvailableSubjects =
            [
                new EnrollmentSubject
                {
                    SubjectId = 5,
                    Name = "Programming I",
                    Description = "Intro",
                    TeacherId = 2,
                    TeacherFirstName = "Laura",
                    TeacherLastName = "Gomez"
                }
            ]
        };
        var service = new EnrollmentService(repository);

        var result = await service.GetAvailableSubjectsAsync(7, CancellationToken.None);

        var subject = Assert.Single(result);
        Assert.Equal(7, repository.ReceivedStudentId);
        Assert.Equal(5, subject.SubjectId);
        Assert.Equal("Laura Gomez", subject.TeacherName);
    }

    [Fact]
    public async Task GetMySubjectsAsync_RejectsInvalidStudentId()
    {
        var service = new EnrollmentService(new FakeEnrollmentRepository());

        await Assert.ThrowsAsync<ArgumentOutOfRangeException>(
            () => service.GetMySubjectsAsync(0, CancellationToken.None));
    }

    [Fact]
    public async Task EnrollAsync_PassesStudentAndSubjectIdsToRepository()
    {
        var repository = new FakeEnrollmentRepository { Result = EnrollmentResult.Created };
        var service = new EnrollmentService(repository);

        var result = await service.EnrollAsync(7, 5, CancellationToken.None);

        Assert.Equal(EnrollmentResult.Created, result);
        Assert.Equal(7, repository.ReceivedStudentId);
        Assert.Equal(5, repository.ReceivedSubjectId);
    }
}

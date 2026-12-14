using AssistQR.Api.DTOs.ClassSession;
using AssistQR.Api.Models;
using AssistQR.Api.Repositories.Interfaces;
using AssistQR.Api.Services;

namespace AssistQR.Api.Tests.Services;

public class ClassServiceTests
{
    [Fact]
    public async Task GetTeacherClassSummariesAsync_WhenRepositoryReturnsSummaries_MapsResultsToResponse()
    {
        var repositorySummaries = new List<TeacherClassSummary>
        {
            new()
            {
                ClassSessionId = 4,
                SubjectId = 5,
                ClassName = "Introducción a Flutter",
                SubjectName = "Programming I",
                SessionDate = new DateOnly(2026, 10, 5),
                StartTime = new TimeOnly(18, 0),
                EndTime = new TimeOnly(19, 20),
                AttendanceCount = 8,
                Status = "CLOSED"
            }
        };
        var sessions = new FakeSessionRepository(repositorySummaries);
        var service = new ClassService(sessions, new FakeSubjectRepository(null));

        var result = await service.GetTeacherClassSummariesAsync(12, CancellationToken.None);

        var summary = Assert.Single(result);
        Assert.Equal(12, sessions.RequestedTeacherId);
        Assert.Equal(4, summary.ClassSessionId);
        Assert.Equal(5, summary.SubjectId);
        Assert.Equal("Introducción a Flutter", summary.ClassName);
        Assert.Equal("Programming I", summary.SubjectName);
        Assert.Equal(new DateOnly(2026, 10, 5), summary.SessionDate);
        Assert.Equal(new TimeOnly(18, 0), summary.StartTime);
        Assert.Equal(new TimeOnly(19, 20), summary.EndTime);
        Assert.Equal(8, summary.AttendanceCount);
        Assert.Equal("CLOSED", summary.Status);
    }

    [Fact]
    public async Task GetTeacherClassSummariesAsync_WhenRepositoryReturnsNoSummaries_ReturnsEmptyList()
    {
        var service = new ClassService(new FakeSessionRepository(), new FakeSubjectRepository(null));

        var result = await service.GetTeacherClassSummariesAsync(12, CancellationToken.None);

        Assert.Empty(result);
    }

    [Theory]
    [InlineData("missing", typeof(KeyNotFoundException))]
    [InlineData("other-teacher", typeof(UnauthorizedAccessException))]
    [InlineData("inactive", typeof(InvalidOperationException))]
    public async Task CreateAsync_WhenSubjectIsNotEligible_DoesNotSave(string scenario, Type errorType)
    {
        Subject? subject = scenario == "missing" ? null : new Subject
        {
            Id = 7,
            TeacherId = scenario == "other-teacher" ? 99 : 12,
            IsActive = scenario != "inactive"
        };
        var sessions = new FakeSessionRepository();
        var service = new ClassService(sessions, new FakeSubjectRepository(subject));
        var request = new CreateClassRequest
        {
            SubjectId = 7,
            ClassName = "Introducción a C#",
            SessionDate = new DateOnly(2026, 10, 6),
            StartTime = new TimeOnly(18, 0),
            EndTime = new TimeOnly(19, 20),
            Latitude = -31.4201m,
            Longitude = -64.1888m,
            AllowedRadiusMeters = 50
        };

        var error = await Record.ExceptionAsync(() => service.CreateAsync(request, 12, CancellationToken.None));

        Assert.NotNull(error);
        Assert.Equal(errorType, error.GetType());
        Assert.Equal(0, sessions.CreateCalls);
    }

    [Theory]
    [InlineData("latitude")]
    [InlineData("longitude")]
    [InlineData("radius")]
    public async Task CreateAsync_WhenLocationConfigurationIsInvalid_RejectsBeforeSaving(string invalidField)
    {
        var sessions = new FakeSessionRepository();
        var subject = new Subject { Id = 7, TeacherId = 12, IsActive = true };
        var service = new ClassService(sessions, new FakeSubjectRepository(subject));
        var request = new CreateClassRequest
        {
            SubjectId = 7,
            ClassName = "Práctica de ubicación",
            SessionDate = new DateOnly(2026, 10, 6),
            StartTime = new TimeOnly(18, 0),
            EndTime = new TimeOnly(19, 20),
            Latitude = invalidField == "latitude" ? 95m : -31.4201m,
            Longitude = invalidField == "longitude" ? 200m : -64.1888m,
            AllowedRadiusMeters = invalidField == "radius" ? 0 : 50
        };

        var error = await Record.ExceptionAsync(() => service.CreateAsync(request, 12, CancellationToken.None));

        Assert.IsType<ArgumentOutOfRangeException>(error);
        Assert.Equal(0, sessions.CreateCalls);
    }

    [Fact]
    public async Task CreateQrClassAsync_WhenTeacherOwnsValidClass_SavesAndReturnsTemporaryQr()
    {
        var classContext = new QrClassContext
        {
            ClassSessionId = 4,
            TeacherId = 12,
            SubjectIsActive = true,
            Status = "SCHEDULED",
            Latitude = -31.4201m,
            Longitude = -64.1888m,
            AllowedRadiusMeters = 50
        };
        var sessions = new FakeSessionRepository(qrClassContext: classContext);
        var service = new ClassService(sessions, new FakeSubjectRepository(null));
        var request = new GenerateQrRequest { DurationSeconds = 30 };
        var before = DateTime.UtcNow;

        var result = await service.CreateQrClassAsync(4, 12, request, CancellationToken.None);

        var after = DateTime.UtcNow;
        Assert.Equal(4, result.ClassSessionId);
        Assert.False(string.IsNullOrWhiteSpace(result.QrToken));
        Assert.Equal(result.QrToken, sessions.SavedQrToken);
        Assert.Equal(4, sessions.SavedClassSessionId);
        Assert.Equal(12, sessions.SavedTeacherId);
        Assert.InRange(result.QrExpiresAt, before.AddSeconds(30), after.AddSeconds(30));
        Assert.Equal(result.QrExpiresAt, sessions.SavedQrExpiresAt);
    }

    [Theory]
    [InlineData("missing", typeof(KeyNotFoundException))]
    [InlineData("other-teacher", typeof(UnauthorizedAccessException))]
    [InlineData("inactive-subject", typeof(InvalidOperationException))]
    [InlineData("closed", typeof(InvalidOperationException))]
    [InlineData("invalid-location", typeof(InvalidOperationException))]
    public async Task CreateQrClassAsync_WhenClassIsNotEligible_DoesNotSave(string scenario, Type errorType)
    {
        QrClassContext? classContext = scenario == "missing" ? null : new QrClassContext
        {
            ClassSessionId = 4,
            TeacherId = scenario == "other-teacher" ? 99 : 12,
            SubjectIsActive = scenario != "inactive-subject",
            Status = scenario == "closed" ? "CLOSED" : "SCHEDULED",
            Latitude = scenario == "invalid-location" ? 95m : -31.4201m,
            Longitude = -64.1888m,
            AllowedRadiusMeters = 50
        };
        var sessions = new FakeSessionRepository(qrClassContext: classContext);
        var service = new ClassService(sessions, new FakeSubjectRepository(null));

        var error = await Record.ExceptionAsync(() => service.CreateQrClassAsync(
            4,
            12,
            new GenerateQrRequest { DurationSeconds = 30 },
            CancellationToken.None));

        Assert.NotNull(error);
        Assert.Equal(errorType, error.GetType());
        Assert.Equal(0, sessions.SaveQrCalls);
    }

    [Fact]
    public async Task UpdateClassSessionAsync_WhenTeacherOwnsScheduledClass_UpdatesAndReturnsNewValues()
    {
        var originalClass = new ClassSession(
            4, 7, new DateOnly(2026, 10, 5), new TimeOnly(18, 0), new TimeOnly(19, 20),
            "old-qr", DateTime.UtcNow.AddSeconds(10), -31.4m, -64.2m, 50, "SCHEDULED", true);
        var sessions = new FakeSessionRepository(classSession: originalClass);
        var subjects = new FakeSubjectRepository(new Subject { Id = 7, TeacherId = 12, IsActive = true });
        var service = new ClassService(sessions, subjects);
        var request = new UpdateClassRequest
        {
            ClassName = "Clase de LINQ",
            SessionDate = new DateOnly(2026, 10, 7),
            StartTime = new TimeOnly(19, 0),
            EndTime = new TimeOnly(20, 20),
            Latitude = -31.4201m,
            Longitude = -64.1888m,
            AllowedRadiusMeters = 75
        };

        var result = await service.UpdateClassSessionAsync(4, request, 12, CancellationToken.None);

        Assert.Equal(1, sessions.UpdateCalls);
        Assert.Equal(4, sessions.UpdatedClassSessionId);
        Assert.Equal(12, sessions.UpdatedTeacherId);
        Assert.Equal(request.ClassName, sessions.UpdatedClassName);
        Assert.Equal(request.SessionDate, sessions.UpdatedSessionDate);
        Assert.Equal(request.StartTime, sessions.UpdatedStartTime);
        Assert.Equal(request.EndTime, sessions.UpdatedEndTime);
        Assert.Equal(request.Latitude, sessions.UpdatedLatitude);
        Assert.Equal(request.Longitude, sessions.UpdatedLongitude);
        Assert.Equal(request.AllowedRadiusMeters, sessions.UpdatedRadiusMeters);
        Assert.Equal(4, result.Id);
        Assert.Equal(7, result.SubjectId);
        Assert.Equal(request.ClassName, result.ClassName);
        Assert.Equal(request.SessionDate, result.SessionDate);
        Assert.Equal(request.StartTime, result.StartTime);
        Assert.Equal(request.EndTime, result.EndTime);
        Assert.Equal(request.Latitude, result.Latitude);
        Assert.Equal(request.Longitude, result.Longitude);
        Assert.Equal(request.AllowedRadiusMeters, result.AllowedRadiusMeters);
        Assert.Equal("SCHEDULED", result.Status);
        Assert.Null(result.QrToken);
        Assert.Null(result.QrExpiresAt);
        Assert.False(result.QrActive);
    }

    [Theory]
    [InlineData("missing", typeof(KeyNotFoundException))]
    [InlineData("other-teacher", typeof(UnauthorizedAccessException))]
    [InlineData("open", typeof(InvalidOperationException))]
    public async Task UpdateClassSessionAsync_WhenClassCannotBeEdited_DoesNotUpdate(string scenario, Type errorType)
    {
        ClassSession? classSession = scenario == "missing" ? null : new ClassSession(
            4, 7, new DateOnly(2026, 10, 5), new TimeOnly(18, 0), new TimeOnly(19, 20),
            null, null, -31.4m, -64.2m, 50, scenario == "open" ? "OPEN" : "SCHEDULED", false);
        var teacherId = scenario == "other-teacher" ? 99 : 12;
        var sessions = new FakeSessionRepository(classSession: classSession);
        var subjects = new FakeSubjectRepository(new Subject { Id = 7, TeacherId = teacherId, IsActive = true });
        var service = new ClassService(sessions, subjects);

        var error = await Record.ExceptionAsync(() => service.UpdateClassSessionAsync(
            4,
            new UpdateClassRequest
            {
                ClassName = "Clase de prueba",
                SessionDate = new DateOnly(2026, 10, 7),
                StartTime = new TimeOnly(19, 0),
                EndTime = new TimeOnly(20, 20),
                Latitude = -31.4201m,
                Longitude = -64.1888m,
                AllowedRadiusMeters = 75
            },
            12,
            CancellationToken.None));

        Assert.NotNull(error);
        Assert.Equal(errorType, error.GetType());
        Assert.Equal(0, sessions.UpdateCalls);
    }

    [Fact]
    public async Task UpdateClassSessionAsync_WhenTimeRangeIsInvalid_DoesNotReadOrUpdateClass()
    {
        var sessions = new FakeSessionRepository();
        var service = new ClassService(sessions, new FakeSubjectRepository(null));

        var error = await Record.ExceptionAsync(() => service.UpdateClassSessionAsync(
            4,
            new UpdateClassRequest
            {
                ClassName = "Clase de prueba",
                SessionDate = new DateOnly(2026, 10, 7),
                StartTime = new TimeOnly(20, 0),
                EndTime = new TimeOnly(19, 0),
                Latitude = -31.4201m,
                Longitude = -64.1888m,
                AllowedRadiusMeters = 75
            },
            12,
            CancellationToken.None));

        Assert.IsType<ArgumentException>(error);
        Assert.Equal(0, sessions.UpdateCalls);
        Assert.Equal(0, sessions.GetClassCalls);
    }

    [Fact]
    public async Task DeleteClassSessionAsync_WhenTeacherOwnsScheduledClass_DeletesClassAndDelegatesTeacherId()
    {
        var classSession = new ClassSession(
            4, 7, new DateOnly(2026, 10, 5), new TimeOnly(18, 0), new TimeOnly(19, 20),
            null, null, -31.4m, -64.2m, 50, "SCHEDULED", false);
        var sessions = new FakeSessionRepository(classSession: classSession);
        var subjects = new FakeSubjectRepository(new Subject { Id = 7, TeacherId = 12, IsActive = true });
        var service = new ClassService(sessions, subjects);

        await service.DeleteClassSessionAsync(4, 12, CancellationToken.None);

        Assert.Equal(1, sessions.DeleteCalls);
        Assert.Equal(4, sessions.DeletedClassSessionId);
        Assert.Equal(12, sessions.DeletedTeacherId);
    }

    [Theory]
    [InlineData("missing", typeof(KeyNotFoundException))]
    [InlineData("other-teacher", typeof(UnauthorizedAccessException))]
    [InlineData("open", typeof(InvalidOperationException))]
    public async Task DeleteClassSessionAsync_WhenClassCannotBeDeleted_DoesNotCallRepository(
        string scenario,
        Type errorType)
    {
        ClassSession? classSession = scenario == "missing" ? null : new ClassSession(
            4, 7, new DateOnly(2026, 10, 5), new TimeOnly(18, 0), new TimeOnly(19, 20),
            null, null, -31.4m, -64.2m, 50, scenario == "open" ? "OPEN" : "SCHEDULED", false);
        var subjectTeacherId = scenario == "other-teacher" ? 99 : 12;
        var sessions = new FakeSessionRepository(classSession: classSession);
        var subjects = new FakeSubjectRepository(
            new Subject { Id = 7, TeacherId = subjectTeacherId, IsActive = true });
        var service = new ClassService(sessions, subjects);

        var error = await Record.ExceptionAsync(() => service.DeleteClassSessionAsync(
            4,
            12,
            CancellationToken.None));

        Assert.NotNull(error);
        Assert.Equal(errorType, error.GetType());
        Assert.Equal(0, sessions.DeleteCalls);
    }

    [Fact]
    public async Task DeleteClassSessionAsync_WhenRepositoryCannotDelete_ThrowsConflictError()
    {
        var classSession = new ClassSession(
            4, 7, new DateOnly(2026, 10, 5), new TimeOnly(18, 0), new TimeOnly(19, 20),
            null, null, -31.4m, -64.2m, 50, "SCHEDULED", false);
        var sessions = new FakeSessionRepository(classSession: classSession, deleteSucceeded: false);
        var subjects = new FakeSubjectRepository(new Subject { Id = 7, TeacherId = 12, IsActive = true });
        var service = new ClassService(sessions, subjects);

        var error = await Record.ExceptionAsync(() => service.DeleteClassSessionAsync(
            4,
            12,
            CancellationToken.None));

        Assert.IsType<InvalidOperationException>(error);
        Assert.Equal(1, sessions.DeleteCalls);
    }


    [Fact]
    public async Task CloseClassSessionAsync_WhenTeacherOwnsOpenClass_ClosesIt()
    {
        var context = new QrClassContext
        {
            ClassSessionId = 4,
            TeacherId = 12,
            SubjectIsActive = true,
            Status = "OPEN",
            Latitude = -31.4m,
            Longitude = -64.2m,
            AllowedRadiusMeters = 50,
            QrActive = true,
            QrExpiresAt = DateTime.UtcNow.AddSeconds(10)
        };
        var sessions = new FakeSessionRepository(qrClassContext: context);
        var service = new ClassService(sessions, new FakeSubjectRepository(null));

        await service.CloseClassSessionAsync(4, 12, CancellationToken.None);

        Assert.Equal(1, sessions.CloseCalls);
        Assert.Equal(4, sessions.ClosedClassSessionId);
        Assert.Equal(12, sessions.ClosedTeacherId);
    }

    [Theory]
    [InlineData("missing", typeof(KeyNotFoundException))]
    [InlineData("other-teacher", typeof(UnauthorizedAccessException))]
    [InlineData("scheduled", typeof(InvalidOperationException))]
    public async Task CloseClassSessionAsync_WhenClassCannotBeClosed_DoesNotCallRepository(
        string scenario,
        Type errorType)
    {
        QrClassContext? context = scenario == "missing" ? null : new QrClassContext
        {
            ClassSessionId = 4,
            TeacherId = scenario == "other-teacher" ? 99 : 12,
            SubjectIsActive = true,
            Status = scenario == "scheduled" ? "SCHEDULED" : "OPEN",
            Latitude = -31.4m,
            Longitude = -64.2m,
            AllowedRadiusMeters = 50,
            QrActive = true,
            QrExpiresAt = DateTime.UtcNow.AddSeconds(10)
        };
        var sessions = new FakeSessionRepository(qrClassContext: context);
        var service = new ClassService(sessions, new FakeSubjectRepository(null));

        var error = await Record.ExceptionAsync(() =>
            service.CloseClassSessionAsync(4, 12, CancellationToken.None));

        Assert.NotNull(error);
        Assert.Equal(errorType, error.GetType());
        Assert.Equal(0, sessions.CloseCalls);
    }

    private sealed class FakeSessionRepository : IClassSessionRepository
    {
        private readonly IReadOnlyList<TeacherClassSummary> _summaries;
        private readonly QrClassContext? _qrClassContext;
        private readonly ClassSession? _classSession;
        private readonly bool _deleteSucceeded;
        private readonly bool _closeSucceeded;

        public FakeSessionRepository(
            IReadOnlyList<TeacherClassSummary>? summaries = null,
            QrClassContext? qrClassContext = null,
            ClassSession? classSession = null,
            bool deleteSucceeded = true,
            bool closeSucceeded = true)
        {
            _summaries = summaries ?? Array.Empty<TeacherClassSummary>();
            _qrClassContext = qrClassContext;
            _classSession = classSession;
            _deleteSucceeded = deleteSucceeded;
            _closeSucceeded = closeSucceeded;
        }

        public int CreateCalls { get; private set; }
        public int? RequestedTeacherId { get; private set; }
        public int SaveQrCalls { get; private set; }
        public int? SavedClassSessionId { get; private set; }
        public int? SavedTeacherId { get; private set; }
        public string? SavedQrToken { get; private set; }
        public DateTime? SavedQrExpiresAt { get; private set; }
        public int UpdateCalls { get; private set; }
        public int GetClassCalls { get; private set; }
        public int? UpdatedClassSessionId { get; private set; }
        public int? UpdatedTeacherId { get; private set; }
        public string? UpdatedClassName { get; private set; }
        public DateOnly? UpdatedSessionDate { get; private set; }
        public TimeOnly? UpdatedStartTime { get; private set; }
        public TimeOnly? UpdatedEndTime { get; private set; }
        public decimal? UpdatedLatitude { get; private set; }
        public decimal? UpdatedLongitude { get; private set; }
        public int? UpdatedRadiusMeters { get; private set; }
        public int DeleteCalls { get; private set; }
        public int? DeletedClassSessionId { get; private set; }
        public int? DeletedTeacherId { get; private set; }
        public int CloseCalls { get; private set; }
        public int? ClosedClassSessionId { get; private set; }
        public int? ClosedTeacherId { get; private set; }

        public Task<int> CreateClassSessionAsync(int subjectId, string className, DateOnly sessionDate,
            TimeOnly startTime, TimeOnly endTime, decimal latitude, decimal longitude,
            int allowedRadiusMeters, CancellationToken cancellationToken)
        {
            CreateCalls++;
            return Task.FromResult(42);
        }

        public Task<IReadOnlyList<TeacherClassSummary>> GetTeacherClassSummariesAsync(
            int teacherId,
            CancellationToken cancellationToken)
        {
            RequestedTeacherId = teacherId;
            return Task.FromResult(_summaries);
        }

        public Task<QrClassContext?> GetQrClassContextAsync(
            int classSessionId,
            CancellationToken cancellationToken)
            => Task.FromResult(_qrClassContext);

        public Task<bool> SaveQrAsync(
            int classSessionId,
            int teacherId,
            string qrToken,
            DateTime qrExpiresAt,
            CancellationToken cancellationToken)
        {
            SaveQrCalls++;
            SavedClassSessionId = classSessionId;
            SavedTeacherId = teacherId;
            SavedQrToken = qrToken;
            SavedQrExpiresAt = qrExpiresAt;
            return Task.FromResult(true);
        }

        public Task<bool> CloseClassSessionAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken)
        {
            CloseCalls++;
            ClosedClassSessionId = classSessionId;
            ClosedTeacherId = teacherId;
            return Task.FromResult(_closeSucceeded);
        }

        public Task<ClassSession?> GetClassSessionByIdAsync(int classSessionId, CancellationToken cancellationToken)
        {
            GetClassCalls++;
            return Task.FromResult(_classSession);
        }

        public Task<bool> UpdateClassSessionAsync(int classSessionId, int teacherId, string className, DateOnly sessionDate,
            TimeOnly startTime, TimeOnly endTime, decimal latitude, decimal longitude,
            int allowedRadiusMeters, CancellationToken cancellationToken)
        {
            UpdateCalls++;
            UpdatedClassSessionId = classSessionId;
            UpdatedTeacherId = teacherId;
            UpdatedClassName = className;
            UpdatedSessionDate = sessionDate;
            UpdatedStartTime = startTime;
            UpdatedEndTime = endTime;
            UpdatedLatitude = latitude;
            UpdatedLongitude = longitude;
            UpdatedRadiusMeters = allowedRadiusMeters;
            return Task.FromResult(true);
        }

        public Task<bool> DeleteClassSessionAsync(int classSessionId, int teacherId,
            CancellationToken cancellationToken)
        {
            DeleteCalls++;
            DeletedClassSessionId = classSessionId;
            DeletedTeacherId = teacherId;
            return Task.FromResult(_deleteSucceeded);
        }
    }

    private sealed class FakeSubjectRepository(Subject? subject) : ISubjectRepository
    {
        public Task<Subject?> GetSubjectByIdAsync(int subjectId, CancellationToken cancellationToken)
            => Task.FromResult(subject);

        public Task<int> CreateSubjectAsync(string name, int teacherId, string? description,
            CancellationToken cancellationToken) => throw new NotImplementedException();

        public Task<IReadOnlyList<Subject>> GetByTeacherIdAsync(int teacherId,
            CancellationToken cancellationToken) => throw new NotImplementedException();
    }
}

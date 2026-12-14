using AssistQR.Api.Services.Interfaces;
using AssistQR.Api.Repositories.Interfaces;
using AssistQR.Api.Models;
using AssistQR.Api.Services;

namespace AssistQR.Api.Tests.Services
{
    public class AttendanceServiceTests
    {
        private static readonly DateTimeOffset FrozenNow = new(2026, 11, 9, 15, 0, 0, TimeSpan.Zero);
        private sealed class FrozenTimeProvider(DateTimeOffset now) : TimeProvider
        {
            public override DateTimeOffset GetUtcNow() => now;
        }

        private static AttendanceService CreateService(IAttendanceRepository repository) =>
            new(repository, new FrozenTimeProvider(FrozenNow));

        private sealed class FakeAttendanceRepository : IAttendanceRepository
        {
            private readonly QrClassContext? qrClassContext;
            private readonly IReadOnlyList<StudentAttendanceHistoryItem> history;
            private readonly IReadOnlyList<TeacherClassAttendanceItem> classAttendance;
            private readonly bool classAttendanceFound;
            private readonly bool registerAttendanceResult;
            private readonly bool studentIsEnrolled;
            private readonly bool studentIsActive;
            public int RegisterAttendanceCallCount { get; private set; }
            public int HistoryRequestedStudentId { get; private set; }
            public int AttendanceRequestedClassSessionId { get; private set; }
            public int AttendanceRequestedTeacherId { get; private set; }

            public FakeAttendanceRepository(
                QrClassContext? qrClassContext,
                bool registerAttendanceResult,
                bool studentIsEnrolled = true,
                bool studentIsActive = true,
                IReadOnlyList<StudentAttendanceHistoryItem>? history = null,
                IReadOnlyList<TeacherClassAttendanceItem>? classAttendance = null,
                bool classAttendanceFound = true)
            {
                this.qrClassContext = qrClassContext;
                this.history = history ?? [];
                this.classAttendance = classAttendance ?? [];
                this.classAttendanceFound = classAttendanceFound;
                this.registerAttendanceResult = registerAttendanceResult;
                this.studentIsEnrolled = studentIsEnrolled;
                this.studentIsActive = studentIsActive;
                this.RegisterAttendanceCallCount = 0;
            }

            public Task<IReadOnlyList<TeacherClassAttendanceItem>?> GetClassAttendanceForTeacherAsync(
                int classSessionId,
                int teacherId,
                CancellationToken cancellationToken)
            {
                AttendanceRequestedClassSessionId = classSessionId;
                AttendanceRequestedTeacherId = teacherId;
                return Task.FromResult<IReadOnlyList<TeacherClassAttendanceItem>?>(
                    classAttendanceFound ? classAttendance : null);
            }
            public Task<IReadOnlyList<StudentAttendanceHistoryItem>> GetStudentAttendanceHistoryAsync(int studentId, CancellationToken cancellationToken)
            {
                HistoryRequestedStudentId = studentId;
                return Task.FromResult(history);
            }

            public Task<QrClassContext?> GetQrClassContextAsync(string qrToken, CancellationToken cancellationToken)
            {
                return Task.FromResult<QrClassContext?>(qrClassContext);
            }
            public Task<StudentAttendanceEligibility> CheckStudentEligibilityAsync(int studentId, int subjectId, CancellationToken cancellationToken) =>
                Task.FromResult(!studentIsActive
                    ? StudentAttendanceEligibility.StudentInactive
                    : studentIsEnrolled
                        ? StudentAttendanceEligibility.Eligible
                        : StudentAttendanceEligibility.NotEnrolled);

            public Task<AttendanceInsertResult> RegisterAttendanceAsync(int classSessionId, int studentId, decimal userLatitude, decimal userLongitude, decimal distance, CancellationToken cancellationToken)
            {
                RegisterAttendanceCallCount++;
                return Task.FromResult(registerAttendanceResult
                    ? AttendanceInsertResult.Registered
                    : AttendanceInsertResult.AlreadyRegistered);
            }
        }


        [Fact]

        public async Task RegisterAttendanceAsync_WhenStudentIsOutsideAllowedRadius_ReturnsFalseAndDoesNotSave()
        {
            // Arrange
            
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                TeacherId = 1,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };

            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true);
            var service = CreateService(repository);

            // Act
            var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 41.8781m,
                userLongitude: -87.6298m,
                cancellationToken: CancellationToken.None);

            // Assert
            Assert.Equal(AttendanceResultCode.OutsideRadius, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]

        public async Task RegisterAttendanceAsync_WhenQrIsExpired_ReturnsFalseAndDoesNotSave()
        {
            // Arrange 
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                TeacherId = 1,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(-10) // Expired QR
            };


            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true);
            var service = CreateService(repository);
            // Act
             var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None);

            // Assert
            Assert.Equal(AttendanceResultCode.QrExpired, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]

        public async Task RegisterAttendanceAsync_WhenQrIsInactive_ReturnsFalseAndDoesNotSave()
        {
            // Arrange
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                TeacherId = 1,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = false,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true);
            var service = CreateService(repository);

            // Act
            var result =  await service.RegisterAttendanceAsync(
                studentId : 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None
                );
            // Assert

            Assert.Equal(AttendanceResultCode.QrInactive, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]

        public async Task RegisterAttendanceAsync_WhenQrIsValidAndStudentIsInsideRadius_ReturnsRepositoryResult()
        {
            // Arrange
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                TeacherId = 1,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true);
            var service = CreateService(repository);
            // Act
            var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None);
            // Assert
            Assert.Equal(AttendanceResultCode.Registered, result);
            Assert.Equal(1, repository.RegisterAttendanceCallCount);
        }
        [Fact]
        public async Task RegisterAttendanceAsync_WhenRepositoryRejectsRegistration_ReturnsFalse()
        {
            // Arrange
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                TeacherId = 1,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: false);
            var service = CreateService(repository);
            // Act
            var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None);
            // Assert
            Assert.Equal(AttendanceResultCode.AlreadyRegistered, result);
            Assert.Equal(1, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task RegisterAttendanceAsync_WhenClassIsNotOpen_ReturnsFalseAndDoesNotSave()
        {
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                TeacherId = 1,
                SubjectIsActive = true,
                Status = "SCHEDULED",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None);

            Assert.Equal(AttendanceResultCode.ClassNotOpen, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task RegisterAttendanceAsync_WhenCurrentTimeIsOutsideScheduledRange_ReturnsFalseAndDoesNotSave()
        {
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(12, 1),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None);

            Assert.Equal(AttendanceResultCode.OutsideClassTime, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task RegisterAttendanceAsync_WhenStudentIsNotEnrolled_ReturnsFalseAndDoesNotSave()
        {
            var qrClassContext = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(qrClassContext, registerAttendanceResult: true, studentIsEnrolled: false);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(
                studentId: 20,
                qrToken: "qr-test-token",
                userLatitude: 40.7128m,
                userLongitude: -74.0060m,
                cancellationToken: CancellationToken.None);

            Assert.Equal(AttendanceResultCode.NotEnrolled, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }


        [Fact]
        public async Task RegisterAttendanceAsync_WhenClassIsClosed_ReturnsClassClosed()
        {
            var context = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                SubjectIsActive = true,
                Status = "CLOSED",
                QrActive = false
            };
            var repository = new FakeAttendanceRepository(context, registerAttendanceResult: true);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(20, "qr-test-token", 0m, 0m, CancellationToken.None);

            Assert.Equal(AttendanceResultCode.ClassClosed, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task RegisterAttendanceAsync_WhenQrTokenIsUnknown_ReturnsInvalidQr()
        {
            var repository = new FakeAttendanceRepository(null, registerAttendanceResult: true);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(20, "unknown-token", 0m, 0m, CancellationToken.None);

            Assert.Equal(AttendanceResultCode.InvalidQr, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task RegisterAttendanceAsync_WhenSubjectIsInactive_ReturnsSubjectInactive()
        {
            var context = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                SubjectIsActive = false,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(context, registerAttendanceResult: true);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(20, "qr-test-token", 0m, 0m, CancellationToken.None);

            Assert.Equal(AttendanceResultCode.SubjectInactive, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task RegisterAttendanceAsync_WhenStudentAccountIsInactive_ReturnsStudentInactive()
        {
            var context = new QrClassContext
            {
                ClassSessionId = 1,
                SubjectId = 3,
                SubjectIsActive = true,
                Status = "OPEN",
                SessionDate = new DateOnly(2026, 11, 9),
                StartTime = new TimeOnly(11, 0),
                EndTime = new TimeOnly(13, 20),
                Latitude = 40.7128m,
                Longitude = -74.0060m,
                AllowedRadiusMeters = 50,
                QrActive = true,
                QrExpiresAt = FrozenNow.UtcDateTime.AddMinutes(10)
            };
            var repository = new FakeAttendanceRepository(context, registerAttendanceResult: true, studentIsActive: false);
            var service = CreateService(repository);

            var result = await service.RegisterAttendanceAsync(20, "qr-test-token", 40.7128m, -74.0060m, CancellationToken.None);

            Assert.Equal(AttendanceResultCode.StudentInactive, result);
            Assert.Equal(0, repository.RegisterAttendanceCallCount);
        }

        [Fact]
        public async Task GetStudentAttendanceHistoryAsync_MapsItemsAndScopesQueryToStudent()
        {
            var repository = new FakeAttendanceRepository(
                null,
                registerAttendanceResult: true,
                history:
                [
                    new StudentAttendanceHistoryItem
                    {
                        AttendanceId = 9,
                        ClassSessionId = 4,
                        SubjectId = 2,
                        SubjectName = "Databases",
                        SessionDate = new DateOnly(2026, 11, 8),
                        StartTime = new TimeOnly(18, 0),
                        EndTime = new TimeOnly(19, 20),
                        RegisteredAt = new DateTime(2026, 11, 8, 18, 12, 0),
                        DistanceMeters = 14.25m
                    }
                ]);
            var service = CreateService(repository);

            var result = await service.GetStudentAttendanceHistoryAsync(42, CancellationToken.None);

            var item = Assert.Single(result);
            Assert.Equal(42, repository.HistoryRequestedStudentId);
            Assert.Equal(9, item.AttendanceId);
            Assert.Equal("Databases", item.SubjectName);
            Assert.Equal(14.25m, item.DistanceMeters);
        }

        [Fact]
        public async Task GetStudentAttendanceHistoryAsync_RejectsInvalidStudentId()
        {
            var service = CreateService(new FakeAttendanceRepository(null, registerAttendanceResult: true));

            await Assert.ThrowsAsync<ArgumentOutOfRangeException>(
                () => service.GetStudentAttendanceHistoryAsync(0, CancellationToken.None));
        }

        [Fact]
        public async Task GetClassAttendanceForTeacherAsync_MapsRowsAndScopesQueryToTeacherAndClass()
        {
            var repository = new FakeAttendanceRepository(
                null,
                registerAttendanceResult: true,
                classAttendance:
                [
                    new TeacherClassAttendanceItem
                    {
                        AttendanceId = 12,
                        StudentId = 27,
                        FirstName = "Ana",
                        LastName = "Lopez",
                        RegisteredAt = new DateTime(2026, 11, 10, 10, 5, 0),
                        DistanceMeters = 8.75m
                    }
                ]);
            var service = CreateService(repository);

            var result = await service.GetClassAttendanceForTeacherAsync(9, 42, CancellationToken.None);

            var item = Assert.Single(result!);
            Assert.Equal(9, repository.AttendanceRequestedClassSessionId);
            Assert.Equal(42, repository.AttendanceRequestedTeacherId);
            Assert.Equal(12, item.AttendanceId);
            Assert.Equal(27, item.StudentId);
            Assert.Equal("Ana", item.FirstName);
            Assert.Equal("Lopez", item.LastName);
            Assert.Equal(8.75m, item.DistanceMeters);
        }

        [Fact]
        public async Task GetClassAttendanceForTeacherAsync_ReturnsNullWhenClassIsNotOwnedByTeacher()
        {
            var repository = new FakeAttendanceRepository(
                null,
                registerAttendanceResult: true,
                classAttendanceFound: false);
            var service = CreateService(repository);

            var result = await service.GetClassAttendanceForTeacherAsync(9, 42, CancellationToken.None);

            Assert.Null(result);
        }

        [Fact]
        public async Task GetClassAttendanceForTeacherAsync_RejectsInvalidIds()
        {
            var service = CreateService(new FakeAttendanceRepository(null, registerAttendanceResult: true));

            await Assert.ThrowsAsync<ArgumentOutOfRangeException>(
                () => service.GetClassAttendanceForTeacherAsync(0, 42, CancellationToken.None));
            await Assert.ThrowsAsync<ArgumentOutOfRangeException>(
                () => service.GetClassAttendanceForTeacherAsync(9, 0, CancellationToken.None));
        }

    }
}

using AssistQR.Api.Repositories.Interfaces;
using AssistQR.Api.Models;
using MySqlConnector;

namespace AssistQR.Api.Repositories

{

    public class AttendanceRepository : IAttendanceRepository
    {
        private readonly MySqlDataSource _dataSource;

       
        public AttendanceRepository(MySqlDataSource dataSource)
        {
            _dataSource = dataSource;
        }

        public async Task<IReadOnlyList<TeacherClassAttendanceItem>?> GetClassAttendanceForTeacherAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken)
        {
            var attendances = new List<TeacherClassAttendanceItem>();
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                SELECT
                    cs.class_session_id,
                    a.attendance_id,
                    u.user_id AS student_id,
                    u.first_name,
                    u.last_name,
                    a.registered_at,
                    a.distance_meters
                FROM class_sessions AS cs
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                LEFT JOIN attendances AS a ON a.class_session_id = cs.class_session_id
                LEFT JOIN users AS u ON u.user_id = a.student_id
                WHERE cs.class_session_id = @ClassSessionId
                  AND s.teacher_id = @TeacherId
                ORDER BY a.registered_at, a.attendance_id;";
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);
            command.Parameters.AddWithValue("@TeacherId", teacherId);

            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            if (!await reader.ReadAsync(cancellationToken))
            {
                return null;
            }

            do
            {
                if (reader.IsDBNull(reader.GetOrdinal("attendance_id")))
                {
                    continue;
                }

                attendances.Add(new TeacherClassAttendanceItem
                {
                    AttendanceId = reader.GetInt32("attendance_id"),
                    StudentId = reader.GetInt32("student_id"),
                    FirstName = reader.GetString("first_name"),
                    LastName = reader.GetString("last_name"),
                    RegisteredAt = reader.GetDateTime("registered_at"),
                    DistanceMeters = reader.GetDecimal("distance_meters")
                });
            } while (await reader.ReadAsync(cancellationToken));

            return attendances;
        }

        public async Task<IReadOnlyList<StudentAttendanceHistoryItem>> GetStudentAttendanceHistoryAsync(
            int studentId,
            CancellationToken cancellationToken)
        {
            var history = new List<StudentAttendanceHistoryItem>();
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                SELECT
                    a.attendance_id,
                    a.class_session_id,
                    s.subject_id,
                    s.name AS subject_name,
                    cs.session_date,
                    cs.start_time,
                    cs.end_time,
                    a.registered_at,
                    a.distance_meters
                FROM attendances AS a
                INNER JOIN class_sessions AS cs ON cs.class_session_id = a.class_session_id
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                WHERE a.student_id = @StudentId
                ORDER BY a.registered_at DESC, a.attendance_id DESC;";
            command.Parameters.AddWithValue("@StudentId", studentId);

            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                history.Add(new StudentAttendanceHistoryItem
                {
                    AttendanceId = reader.GetInt32("attendance_id"),
                    ClassSessionId = reader.GetInt32("class_session_id"),
                    SubjectId = reader.GetInt32("subject_id"),
                    SubjectName = reader.GetString("subject_name"),
                    SessionDate = DateOnly.FromDateTime(reader.GetDateTime("session_date")),
                    StartTime = TimeOnly.FromTimeSpan(reader.GetTimeSpan("start_time")),
                    EndTime = TimeOnly.FromTimeSpan(reader.GetTimeSpan("end_time")),
                    RegisteredAt = reader.GetDateTime("registered_at"),
                    DistanceMeters = reader.GetDecimal("distance_meters")
                });
            }

            return history;
        }

        public async Task<QrClassContext?> GetQrClassContextAsync(
            string qrToken,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = 
                    @"SELECT
                    cs.class_session_id,
                    cs.subject_id,
                    s.teacher_id,
                    s.active AS subject_is_active,
                    cs.status,
                    cs.session_date,
                    cs.start_time,
                    cs.end_time,
                    cs.latitude,
                    cs.longitude,
                    cs.allowed_radius_meters,
                    cs.qr_active,
                    cs.qr_expires_at
                FROM class_sessions AS cs
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                WHERE cs.qr_token = @QrToken;";

            command.Parameters.AddWithValue("@QrToken", qrToken);
            
            using var reader = await command.ExecuteReaderAsync(cancellationToken);
            if (await reader.ReadAsync(cancellationToken))
            {
                return new QrClassContext
                {
                    ClassSessionId = reader.GetInt32("class_session_id"),
                    SubjectId = reader.GetInt32("subject_id"),
                    TeacherId = reader.GetInt32("teacher_id"),
                    SubjectIsActive = reader.GetBoolean("subject_is_active"),
                    Status = reader.GetString("status"),
                    SessionDate = DateOnly.FromDateTime(reader.GetDateTime("session_date")),
                    StartTime = TimeOnly.FromTimeSpan(reader.GetTimeSpan("start_time")),
                    EndTime = TimeOnly.FromTimeSpan(reader.GetTimeSpan("end_time")),
                    Latitude = reader.GetDecimal("latitude"),
                    Longitude = reader.GetDecimal("longitude"),
                    AllowedRadiusMeters = reader.GetInt32("allowed_radius_meters"),
                    QrActive = reader.GetBoolean("qr_active"),
                    QrExpiresAt = reader.IsDBNull(reader.GetOrdinal("qr_expires_at")) ? null : reader.GetDateTime("qr_expires_at")
                };
            }
            return null;
        }

        public async Task<StudentAttendanceEligibility> CheckStudentEligibilityAsync(
            int studentId,
            int subjectId,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                SELECT role, active FROM users WHERE user_id = @StudentId;";
            command.Parameters.AddWithValue("@StudentId", studentId);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            if (!await reader.ReadAsync(cancellationToken) ||
                !reader.GetBoolean("active") ||
                reader.GetString("role") != "STUDENT")
            {
                return StudentAttendanceEligibility.StudentInactive;
            }
            await reader.DisposeAsync();

            await using var enrollmentCommand = connection.CreateCommand();
            enrollmentCommand.CommandText = @"
                SELECT EXISTS (
                    SELECT 1 FROM enrollments
                    WHERE student_id = @StudentId AND subject_id = @SubjectId AND active = 1
                );";
            enrollmentCommand.Parameters.AddWithValue("@StudentId", studentId);
            enrollmentCommand.Parameters.AddWithValue("@SubjectId", subjectId);
            var enrolled = Convert.ToInt32(await enrollmentCommand.ExecuteScalarAsync(cancellationToken)) == 1;
            return enrolled ? StudentAttendanceEligibility.Eligible : StudentAttendanceEligibility.NotEnrolled;
        }
        public async Task<AttendanceInsertResult> RegisterAttendanceAsync(
            int classSessionId,
            int studentId,
            decimal latitude,
            decimal longitude,
            decimal distanceMeters,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                INSERT INTO attendances (
                    student_id,
                    class_session_id,
                    registration_latitude,
                    registration_longitude,
                    distance_meters)
                VALUES (
                    @StudentId,
                    @ClassSessionId,
                    @Latitude,
                    @Longitude,
                    @DistanceMeters);";

            command.Parameters.AddWithValue("@StudentId", studentId);
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);
            command.Parameters.AddWithValue("@Latitude", latitude);
            command.Parameters.AddWithValue("@Longitude", longitude);
            command.Parameters.AddWithValue("@DistanceMeters", distanceMeters);

            try
            {
                await command.ExecuteNonQueryAsync(cancellationToken);
                return AttendanceInsertResult.Registered;
            }
            catch (MySqlException exception) when (exception.Number == 1062)
            {
                return AttendanceInsertResult.AlreadyRegistered;
            }

        }
            

    }
}

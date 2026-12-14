using AssistQR.Api.DTOs.ClassSession;
using AssistQR.Api.Models;
using AssistQR.Api.Repositories.Interfaces;
using MySqlConnector;

namespace AssistQR.Api.Repositories
{
    public class ClassSessionRepository : IClassSessionRepository
    {
        private readonly MySqlDataSource _dataSource;

        public ClassSessionRepository(MySqlDataSource dataSource)
        {
            _dataSource = dataSource;
        }
        public async Task<int> CreateClassSessionAsync(
            int subjectId,
            string className,
            DateOnly sessionDate,
            TimeOnly startTime,
            TimeOnly endTime,
            decimal latitude,
            decimal longitude,
            int allowedRadiusMeters,
            CancellationToken cancellationToken)
        {

            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();

            command.CommandText = @"
                INSERT INTO class_sessions (subject_id, class_name, session_date, start_time, end_time, latitude, longitude, allowed_radius_meters, status, qr_active)
                VALUES (@SubjectId, @ClassName, @SessionDate, @StartTime, @EndTime, @Latitude, @Longitude, @AllowedRadiusMeters, 'SCHEDULED', 0);";
            
            command.Parameters.AddWithValue("@SubjectId", subjectId);
            command.Parameters.AddWithValue("@ClassName", className);
            command.Parameters.AddWithValue("@SessionDate", sessionDate.ToString("yyyy-MM-dd"));
            command.Parameters.AddWithValue("@StartTime", startTime.ToString("HH:mm:ss"));
            command.Parameters.AddWithValue("@EndTime", endTime.ToString("HH:mm:ss"));
            command.Parameters.AddWithValue("@Latitude", latitude);
            command.Parameters.AddWithValue("@Longitude", longitude);
            command.Parameters.AddWithValue("@AllowedRadiusMeters", allowedRadiusMeters);


            await command.ExecuteNonQueryAsync(cancellationToken);
            return Convert.ToInt32(command.LastInsertedId);

        }

        public async Task<IReadOnlyList<TeacherClassSummary>> GetTeacherClassSummariesAsync(
            int teacherId,
            CancellationToken cancellationToken)
        {
            var summaries = new List<TeacherClassSummary>();
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                SELECT
                    cs.class_session_id,
                    cs.subject_id,
                    cs.class_name,
                    s.name AS subject_name,
                    cs.session_date,
                    cs.start_time,
                    cs.end_time,
                    cs.status,
                    COUNT(a.attendance_id) AS attendance_count
                FROM class_sessions AS cs
                INNER JOIN subjects AS s ON cs.subject_id = s.subject_id
                LEFT JOIN attendances AS a ON cs.class_session_id = a.class_session_id
                WHERE s.teacher_id = @TeacherId
                GROUP BY
                    cs.class_session_id,
                    cs.subject_id,
                    cs.class_name,
                    s.name,
                    cs.session_date,
                    cs.start_time,
                    cs.end_time,
                    cs.status
                ORDER BY cs.session_date DESC, cs.start_time DESC;";
            command.Parameters.AddWithValue("@TeacherId", teacherId);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                summaries.Add(new TeacherClassSummary
                {
                    ClassSessionId = reader.GetInt32("class_session_id"),
                    SubjectId = reader.GetInt32("subject_id"),
                    ClassName = reader.GetString("class_name"),
                    SubjectName = reader.GetString("subject_name"),
                    SessionDate = DateOnly.FromDateTime(reader.GetDateTime("session_date")),
                    StartTime = TimeOnly.FromTimeSpan(reader.GetTimeSpan("start_time")),
                    EndTime = TimeOnly.FromTimeSpan(reader.GetTimeSpan("end_time")),
                    Status = reader.GetString("status"),
                    AttendanceCount = checked((int)reader.GetInt64("attendance_count"))
                });
            }
            return summaries;
        }

        public async Task<QrClassContext?> GetQrClassContextAsync(
            int classSessionId,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                SELECT
                    cs.class_session_id,
                    s.teacher_id,
                    s.active AS subject_active,
                    cs.status,
                    cs.latitude,
                    cs.longitude,
                    cs.allowed_radius_meters
                FROM class_sessions AS cs
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                WHERE cs.class_session_id = @ClassSessionId;";
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);

            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            if (!await reader.ReadAsync(cancellationToken))
            {
                return null;
            }

            return new QrClassContext
            {
                ClassSessionId = reader.GetInt32("class_session_id"),
                TeacherId = reader.GetInt32("teacher_id"),
                SubjectIsActive = reader.GetBoolean("subject_active"),
                Status = reader.GetString("status"),
                Latitude = reader.GetDecimal("latitude"),
                Longitude = reader.GetDecimal("longitude"),
                AllowedRadiusMeters = reader.GetInt32("allowed_radius_meters")
            };
        }

        public async Task<bool> SaveQrAsync(
            int classSessionId,
            int teacherId,
            string qrToken,
            DateTime qrExpiresAt,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                UPDATE class_sessions AS cs
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                SET cs.qr_token = @QrToken,
                    cs.qr_expires_at = @QrExpiresAt,
                    cs.qr_active = 1,
                    cs.status = 'OPEN'
                WHERE cs.class_session_id = @ClassSessionId
                    AND s.teacher_id = @TeacherId
                    AND s.active = 1
                    AND cs.status IN ('SCHEDULED', 'OPEN');";
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);
            command.Parameters.AddWithValue("@TeacherId", teacherId);
            command.Parameters.AddWithValue("@QrToken", qrToken);
            command.Parameters.AddWithValue("@QrExpiresAt", qrExpiresAt);

            var affectedRows = await command.ExecuteNonQueryAsync(cancellationToken);
            return affectedRows == 1;
        }

        public async Task<bool> CloseClassSessionAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                UPDATE class_sessions AS cs
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                SET cs.status = 'CLOSED',
                    cs.qr_active = 0
                WHERE cs.class_session_id = @ClassSessionId
                    AND s.teacher_id = @TeacherId
                    AND cs.status = 'OPEN';";
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);
            command.Parameters.AddWithValue("@TeacherId", teacherId);

            return await command.ExecuteNonQueryAsync(cancellationToken) == 1;
        }

        public async Task<ClassSession?> GetClassSessionByIdAsync(
            int classSessionId,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                SELECT
                    class_session_id,
                    subject_id,
                    class_name,
                    session_date,
                    start_time,
                    end_time,
                    latitude,
                    longitude,
                    allowed_radius_meters,
                    status,
                    qr_token,
                    qr_expires_at,
                    qr_active
                FROM class_sessions
                WHERE class_session_id = @ClassSessionId;";
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            if (!await reader.ReadAsync(cancellationToken))
            {
                return null;
            }
            var qrTokenOrdinal = reader.GetOrdinal("qr_token");
            var qrExpiresAtOrdinal = reader.GetOrdinal("qr_expires_at");
            return new ClassSession(
                reader.GetInt32("class_session_id"),
                reader.GetInt32("subject_id"),
                DateOnly.FromDateTime(reader.GetDateTime("session_date")),
                TimeOnly.FromTimeSpan(reader.GetTimeSpan("start_time")),
                TimeOnly.FromTimeSpan(reader.GetTimeSpan("end_time")),
                reader.IsDBNull(qrTokenOrdinal) ? null : reader.GetString(qrTokenOrdinal),
                reader.IsDBNull(qrExpiresAtOrdinal) ? null : reader.GetDateTime(qrExpiresAtOrdinal),
                reader.GetDecimal("latitude"),
                reader.GetDecimal("longitude"),
                reader.GetInt32("allowed_radius_meters"),
                reader.GetString("status"),
                reader.GetBoolean("qr_active"))
            {
                ClassName = reader.GetString("class_name")
            };
        }

        public async Task<bool> UpdateClassSessionAsync(
            int classSessionId,
            int teacherId,
            string className,
            DateOnly sessionDate,
            TimeOnly startTime,
            TimeOnly endTime,
            decimal latitude,
            decimal longitude,
            int allowedRadiusMeters,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var command = connection.CreateCommand();
            command.CommandText = @"
                UPDATE class_sessions AS cs
                INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                SET cs.class_name = @ClassName,
                    cs.session_date = @SessionDate,
                    cs.start_time = @StartTime,
                    cs.end_time = @EndTime,
                    cs.latitude = @Latitude,
                    cs.longitude = @Longitude,
                    cs.allowed_radius_meters = @AllowedRadiusMeters,
                    cs.qr_token = NULL,
                    cs.qr_expires_at = NULL,
                    cs.qr_active = 0
                WHERE cs.class_session_id = @ClassSessionId
                    AND s.teacher_id = @TeacherId
                    AND cs.status = 'SCHEDULED';";
            command.Parameters.AddWithValue("@ClassSessionId", classSessionId);
            command.Parameters.AddWithValue("@TeacherId", teacherId);
            command.Parameters.AddWithValue("@ClassName", className);
            command.Parameters.AddWithValue("@SessionDate", sessionDate.ToString("yyyy-MM-dd"));
            command.Parameters.AddWithValue("@StartTime", startTime.ToString("HH:mm:ss"));
            command.Parameters.AddWithValue("@EndTime", endTime.ToString("HH:mm:ss"));
            command.Parameters.AddWithValue("@Latitude", latitude);
            command.Parameters.AddWithValue("@Longitude", longitude);
            command.Parameters.AddWithValue("@AllowedRadiusMeters", allowedRadiusMeters);

            var affectedRows = await command.ExecuteNonQueryAsync(cancellationToken);
            return affectedRows == 1;
        }

        public async Task<bool> DeleteClassSessionAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken)
        {
            await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
            await using var transaction = await connection.BeginTransactionAsync(cancellationToken);

            try
            {
                await using var attendanceCommand = connection.CreateCommand();
                attendanceCommand.Transaction = transaction;
                attendanceCommand.CommandText = @"
                    DELETE a
                    FROM attendances AS a
                    INNER JOIN class_sessions AS cs ON cs.class_session_id = a.class_session_id
                    INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                    WHERE cs.class_session_id = @ClassSessionId
                        AND s.teacher_id = @TeacherId
                        AND cs.status = 'SCHEDULED';";
                attendanceCommand.Parameters.AddWithValue("@ClassSessionId", classSessionId);
                attendanceCommand.Parameters.AddWithValue("@TeacherId", teacherId);
                await attendanceCommand.ExecuteNonQueryAsync(cancellationToken);

                await using var classCommand = connection.CreateCommand();
                classCommand.Transaction = transaction;
                classCommand.CommandText = @"
                    DELETE cs
                    FROM class_sessions AS cs
                    INNER JOIN subjects AS s ON s.subject_id = cs.subject_id
                    WHERE cs.class_session_id = @ClassSessionId
                        AND s.teacher_id = @TeacherId
                        AND cs.status = 'SCHEDULED';";
                classCommand.Parameters.AddWithValue("@ClassSessionId", classSessionId);
                classCommand.Parameters.AddWithValue("@TeacherId", teacherId);

                var deletedClasses = await classCommand.ExecuteNonQueryAsync(cancellationToken);
                if (deletedClasses != 1)
                {
                    await transaction.RollbackAsync(cancellationToken);
                    return false;
                }

                await transaction.CommitAsync(cancellationToken);
                return true;
            }
            catch
            {
                await transaction.RollbackAsync(CancellationToken.None);
                throw;
            }
        }
    }
}

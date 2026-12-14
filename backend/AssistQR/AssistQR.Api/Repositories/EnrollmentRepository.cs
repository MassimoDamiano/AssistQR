using AssistQR.Api.Models;
using AssistQR.Api.Repositories.Interfaces;
using MySqlConnector;

namespace AssistQR.Api.Repositories;

public sealed class EnrollmentRepository : IEnrollmentRepository
{
    private readonly MySqlDataSource _dataSource;

    public EnrollmentRepository(MySqlDataSource dataSource) => _dataSource = dataSource;

    public Task<IReadOnlyList<EnrollmentSubject>> GetAvailableSubjectsAsync(int studentId, CancellationToken cancellationToken) =>
        GetSubjectsAsync(studentId, availableOnly: true, cancellationToken);

    public Task<IReadOnlyList<EnrollmentSubject>> GetStudentSubjectsAsync(int studentId, CancellationToken cancellationToken) =>
        GetSubjectsAsync(studentId, availableOnly: false, cancellationToken);

    public async Task<EnrollmentResult> EnrollAsync(int studentId, int subjectId, CancellationToken cancellationToken)
    {
        await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);

        if (!await ExistsAsync(connection,
                "SELECT EXISTS (SELECT 1 FROM users WHERE user_id = @Id AND role = 'STUDENT' AND active = 1);",
                studentId, cancellationToken))
        {
            return EnrollmentResult.StudentUnavailable;
        }

        if (!await ExistsAsync(connection,
                "SELECT EXISTS (SELECT 1 FROM subjects WHERE subject_id = @Id AND active = 1);",
                subjectId, cancellationToken))
        {
            return EnrollmentResult.SubjectUnavailable;
        }

        await using var command = connection.CreateCommand();
        command.CommandText = "INSERT INTO enrollments (student_id, subject_id) VALUES (@StudentId, @SubjectId);";
        command.Parameters.AddWithValue("@StudentId", studentId);
        command.Parameters.AddWithValue("@SubjectId", subjectId);

        try
        {
            await command.ExecuteNonQueryAsync(cancellationToken);
            return EnrollmentResult.Created;
        }
        catch (MySqlException exception) when (exception.Number == 1062)
        {
            return EnrollmentResult.AlreadyEnrolled;
        }
    }

    private async Task<IReadOnlyList<EnrollmentSubject>> GetSubjectsAsync(int studentId, bool availableOnly, CancellationToken cancellationToken)
    {
        var subjects = new List<EnrollmentSubject>();
        await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
        await using var command = connection.CreateCommand();
        command.CommandText = availableOnly
            ? @"
                SELECT s.subject_id, s.name, s.description, u.user_id AS teacher_id,
                       u.first_name AS teacher_first_name, u.last_name AS teacher_last_name
                FROM subjects AS s
                INNER JOIN users AS u ON u.user_id = s.teacher_id
                WHERE s.active = 1 AND u.active = 1
                  AND NOT EXISTS (
                      SELECT 1 FROM enrollments AS e
                      WHERE e.subject_id = s.subject_id AND e.student_id = @StudentId
                  )
                ORDER BY s.name;"
            : @"
                SELECT s.subject_id, s.name, s.description, u.user_id AS teacher_id,
                       u.first_name AS teacher_first_name, u.last_name AS teacher_last_name
                FROM enrollments AS e
                INNER JOIN subjects AS s ON s.subject_id = e.subject_id
                INNER JOIN users AS u ON u.user_id = s.teacher_id
                WHERE e.student_id = @StudentId AND e.active = 1
                  AND s.active = 1 AND u.active = 1
                ORDER BY s.name;";
        command.Parameters.AddWithValue("@StudentId", studentId);

        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        while (await reader.ReadAsync(cancellationToken))
        {
            subjects.Add(new EnrollmentSubject
            {
                SubjectId = reader.GetInt32("subject_id"),
                Name = reader.GetString("name"),
                Description = reader.IsDBNull(reader.GetOrdinal("description")) ? null : reader.GetString("description"),
                TeacherId = reader.GetInt32("teacher_id"),
                TeacherFirstName = reader.GetString("teacher_first_name"),
                TeacherLastName = reader.GetString("teacher_last_name")
            });
        }

        return subjects;
    }

    private static async Task<bool> ExistsAsync(MySqlConnection connection, string sql, int id, CancellationToken cancellationToken)
    {
        await using var command = connection.CreateCommand();
        command.CommandText = sql;
        command.Parameters.AddWithValue("@Id", id);
        return Convert.ToInt32(await command.ExecuteScalarAsync(cancellationToken)) == 1;
    }
}

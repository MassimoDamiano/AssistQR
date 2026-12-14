using AssistQR.Api.Models;

namespace AssistQR.Api.Repositories.Interfaces
{
    public interface IAttendanceRepository
    {
        Task<IReadOnlyList<TeacherClassAttendanceItem>?> GetClassAttendanceForTeacherAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken);

        Task<IReadOnlyList<StudentAttendanceHistoryItem>> GetStudentAttendanceHistoryAsync(
            int studentId,
            CancellationToken cancellationToken);

        Task<AttendanceInsertResult> RegisterAttendanceAsync(
            int classSessionId,
            int studentId,
            decimal latitude,
            decimal longitude,
            decimal distanceMeters,
            CancellationToken cancellationToken);

        Task<QrClassContext?> GetQrClassContextAsync(
            string qrToken,
            CancellationToken cancellationToken);

        Task<StudentAttendanceEligibility> CheckStudentEligibilityAsync(
            int studentId,
            int subjectId,
            CancellationToken cancellationToken);
    }
}

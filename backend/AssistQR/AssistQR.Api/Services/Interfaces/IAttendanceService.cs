using AssistQR.Api.DTOs.Attendance;
﻿using AssistQR.Api.Models;

namespace AssistQR.Api.Services.Interfaces
{
    public interface IAttendanceService
    {
        Task<IReadOnlyList<TeacherClassAttendanceItemResponse>?> GetClassAttendanceForTeacherAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken);

        Task<IReadOnlyList<StudentAttendanceHistoryItemResponse>> GetStudentAttendanceHistoryAsync(
            int studentId,
            CancellationToken cancellationToken);

        Task<AttendanceResultCode> RegisterAttendanceAsync(
            int studentId,
            string qrToken,
            decimal userLatitude,
            decimal userLongitude,
            CancellationToken cancellationToken);
       
    }
}

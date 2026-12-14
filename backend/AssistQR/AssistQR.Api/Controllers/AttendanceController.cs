using Microsoft.AspNetCore.Mvc;
using AssistQR.Api.Services.Interfaces;
using AssistQR.Api.DTOs.Attendance;
using AssistQR.Api.Models;
using Microsoft.AspNetCore.Authorization;
using System.Security.Claims;


namespace AssistQR.Api.Controllers
{
    [ApiController]
    [Route("api/v1/attendance")]
    public class AttendanceController : ControllerBase
    {
        private readonly IAttendanceService _attendanceService;
        public AttendanceController(IAttendanceService attendanceService)
        {
            _attendanceService = attendanceService;
        }

        [HttpGet("~/api/v1/classes/{classSessionId:int}/attendances")]
        [Authorize(Roles = "TEACHER")]
        public async Task<ActionResult<IReadOnlyList<TeacherClassAttendanceItemResponse>>> GetClassAttendance(
            int classSessionId,
            CancellationToken cancellationToken)
        {
            if (classSessionId <= 0)
            {
                return BadRequest();
            }

            var teacherIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(teacherIdClaim, out var teacherId) || teacherId <= 0)
            {
                return Unauthorized();
            }

            var attendances = await _attendanceService.GetClassAttendanceForTeacherAsync(
                classSessionId,
                teacherId,
                cancellationToken);

            return attendances is null ? NotFound() : Ok(attendances);
        }

        [HttpGet("mine")]
        [Authorize(Roles = "STUDENT")]
        public async Task<ActionResult<IReadOnlyList<StudentAttendanceHistoryItemResponse>>> GetMyHistory(
            CancellationToken cancellationToken)
        {
            var userIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(userIdClaim, out var studentId) || studentId <= 0)
            {
                return Unauthorized();
            }

            var history = await _attendanceService.GetStudentAttendanceHistoryAsync(studentId, cancellationToken);
            return Ok(history);
        }

        [HttpPost()]
        [Authorize(Roles = "STUDENT")]
        public async Task<IActionResult> RegisterAttendanceAsync(
            [FromBody] RegisterAttendanceRequest request,
            CancellationToken cancellationToken)
        {
            var userIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(userIdClaim, out var studentId) || studentId <= 0)
            {
                return Unauthorized();
            }

            var result = await _attendanceService.RegisterAttendanceAsync(
                studentId: studentId,
                qrToken: request.QrToken,
                userLatitude: request.Latitude,
                userLongitude: request.Longitude,
                cancellationToken: cancellationToken);

            if (result == AttendanceResultCode.Registered)
            {
                return Ok(new { code = "REGISTERED", message = "Attendance registered." });
            }

            var (status, code, detail) = result switch
            {
                AttendanceResultCode.InvalidQr => (StatusCodes.Status400BadRequest, "QR_INVALID", "The QR token is invalid."),
                AttendanceResultCode.QrExpired => (StatusCodes.Status410Gone, "QR_EXPIRED", "The QR code has expired."),
                AttendanceResultCode.QrInactive => (StatusCodes.Status409Conflict, "QR_INACTIVE", "The QR code is inactive."),
                AttendanceResultCode.ClassClosed => (StatusCodes.Status409Conflict, "CLASS_CLOSED", "The class is closed."),
                AttendanceResultCode.ClassNotOpen => (StatusCodes.Status409Conflict, "CLASS_NOT_OPEN", "The class is not open for attendance."),
                AttendanceResultCode.SubjectInactive => (StatusCodes.Status409Conflict, "SUBJECT_INACTIVE", "The subject is inactive."),
                AttendanceResultCode.StudentInactive => (StatusCodes.Status403Forbidden, "STUDENT_INACTIVE", "The student account is inactive."),
                AttendanceResultCode.NotEnrolled => (StatusCodes.Status403Forbidden, "NOT_ENROLLED", "The student is not actively enrolled in this subject."),
                AttendanceResultCode.OutsideClassTime => (StatusCodes.Status409Conflict, "OUTSIDE_CLASS_TIME", "Attendance is accepted only on the scheduled date and time."),
                AttendanceResultCode.OutsideRadius => (StatusCodes.Status400BadRequest, "OUTSIDE_RADIUS", "The reported location is outside the allowed radius."),
                AttendanceResultCode.AlreadyRegistered => (StatusCodes.Status409Conflict, "ALREADY_REGISTERED", "Attendance has already been registered for this class."),
                _ => (StatusCodes.Status500InternalServerError, "ATTENDANCE_FAILED", "Attendance could not be registered.")
            };

            var problem = new ProblemDetails
            {
                Status = status,
                Title = "Attendance rejected",
                Detail = detail
            };
            problem.Extensions["code"] = code;
            return StatusCode(status, problem);
        }
    }
}

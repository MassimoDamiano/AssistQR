using AssistQR.Api.DTOs.Attendance;
﻿using AssistQR.Api.Models;
using AssistQR.Api.Repositories.Interfaces;
using AssistQR.Api.Services.Interfaces;

namespace AssistQR.Api.Services
{
    public class AttendanceService : IAttendanceService
    {
        private readonly IAttendanceRepository _attendanceRepository;
        private readonly TimeProvider _timeProvider;
        private static readonly TimeZoneInfo ClassTimeZone =
            TimeZoneInfo.FindSystemTimeZoneById("America/Argentina/Buenos_Aires");

        public AttendanceService(IAttendanceRepository attendanceRepository, TimeProvider? timeProvider = null)
        {
            _attendanceRepository = attendanceRepository;
            _timeProvider = timeProvider ?? TimeProvider.System;
        }

        public async Task<IReadOnlyList<TeacherClassAttendanceItemResponse>?> GetClassAttendanceForTeacherAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken)
        {
            if (classSessionId <= 0)
            {
                throw new ArgumentOutOfRangeException(nameof(classSessionId), "Class session ID must be greater than zero.");
            }

            if (teacherId <= 0)
            {
                throw new ArgumentOutOfRangeException(nameof(teacherId), "Teacher ID must be greater than zero.");
            }

            var attendances = await _attendanceRepository.GetClassAttendanceForTeacherAsync(
                classSessionId,
                teacherId,
                cancellationToken);

            return attendances?.Select(item => new TeacherClassAttendanceItemResponse
            {
                AttendanceId = item.AttendanceId,
                StudentId = item.StudentId,
                FirstName = item.FirstName,
                LastName = item.LastName,
                RegisteredAt = item.RegisteredAt,
                DistanceMeters = item.DistanceMeters
            }).ToList();
        }

        public async Task<IReadOnlyList<StudentAttendanceHistoryItemResponse>> GetStudentAttendanceHistoryAsync(
            int studentId,
            CancellationToken cancellationToken)
        {
            if (studentId <= 0)
            {
                throw new ArgumentOutOfRangeException(nameof(studentId), "Student ID must be greater than zero.");
            }

            var history = await _attendanceRepository.GetStudentAttendanceHistoryAsync(studentId, cancellationToken);
            return history.Select(item => new StudentAttendanceHistoryItemResponse
            {
                AttendanceId = item.AttendanceId,
                ClassSessionId = item.ClassSessionId,
                SubjectId = item.SubjectId,
                SubjectName = item.SubjectName,
                SessionDate = item.SessionDate,
                StartTime = item.StartTime,
                EndTime = item.EndTime,
                RegisteredAt = item.RegisteredAt,
                DistanceMeters = item.DistanceMeters
            }).ToList();
        }

        public async Task<AttendanceResultCode> RegisterAttendanceAsync(
            int studentId,
            string qrToken,
            decimal userLatitude,
            decimal userLongitude,
            CancellationToken cancellationToken)
        {
            var qrContext = await _attendanceRepository.GetQrClassContextAsync(qrToken, cancellationToken);
            if (qrContext is null)
            {
                return AttendanceResultCode.InvalidQr;
            }

            if (qrContext.Status == "CLOSED")
            {
                return AttendanceResultCode.ClassClosed;
            }

            if (!qrContext.SubjectIsActive)
            {
                return AttendanceResultCode.SubjectInactive;
            }

            if (qrContext.Status != "OPEN")
            {
                return AttendanceResultCode.ClassNotOpen;
            }

            if (!qrContext.QrActive)
            {
                return AttendanceResultCode.QrInactive;
            }

            if (qrContext.QrExpiresAt is null ||
                qrContext.QrExpiresAt <= _timeProvider.GetUtcNow().UtcDateTime)
            {
                return AttendanceResultCode.QrExpired;
            }

            var eligibility = await _attendanceRepository.CheckStudentEligibilityAsync(
                studentId,
                qrContext.SubjectId,
                cancellationToken);
            if (eligibility == StudentAttendanceEligibility.StudentInactive)
            {
                return AttendanceResultCode.StudentInactive;
            }
            if (eligibility == StudentAttendanceEligibility.NotEnrolled)
            {
                return AttendanceResultCode.NotEnrolled;
            }

            var localNow = TimeZoneInfo.ConvertTime(_timeProvider.GetUtcNow(), ClassTimeZone);
            var localDate = DateOnly.FromDateTime(localNow.DateTime);
            var localTime = TimeOnly.FromDateTime(localNow.DateTime);
            if (qrContext.SessionDate != localDate ||
                localTime < qrContext.StartTime ||
                localTime >= qrContext.EndTime)
            {
                return AttendanceResultCode.OutsideClassTime;
            }
            var distance = CalculateDistance(qrContext.Latitude, qrContext.Longitude, userLatitude, userLongitude);
            if (distance > qrContext.AllowedRadiusMeters)
            {
                return AttendanceResultCode.OutsideRadius;
            }

            var registrationResult = await _attendanceRepository.RegisterAttendanceAsync(
                qrContext.ClassSessionId,
                studentId,
                userLatitude,
                userLongitude,
                (decimal)distance,
                cancellationToken);

            return registrationResult == AttendanceInsertResult.Registered
                ? AttendanceResultCode.Registered
                : AttendanceResultCode.AlreadyRegistered;

        }
       
        private double CalculateDistance(decimal lat1, decimal lon1, decimal lat2, decimal lon2)
        {
            var R = 6371000; // Radius of the Earth in meters
            var dLat = ToRadians((double)(lat2 - lat1));
            var dLon = ToRadians((double)(lon2 - lon1));
            var a = Math.Sin(dLat / 2) * Math.Sin(dLat / 2) +
                    Math.Cos(ToRadians((double)lat1)) * Math.Cos(ToRadians((double)lat2)) *
                    Math.Sin(dLon / 2) * Math.Sin(dLon / 2);
            var c = 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a));
            return R * c; // Distance in meters
        }
        private double ToRadians(double angle)
        {
            return angle * (Math.PI / 180);
        }
    }
}

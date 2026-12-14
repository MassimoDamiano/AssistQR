namespace AssistQR.Api.DTOs.Attendance
{
    public class RegisterAttendanceRequest
    {
        public string QrToken { get; set; } = string.Empty;
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        
    }
}

using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace Demo.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ReportController : ControllerBase
{
    private static bool IsSafeName_p1(string value)
    {
        return System.Text.RegularExpressions.Regex.IsMatch(value, @"^[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*$");
    }

    [HttpGet("list")]
    public IActionResult List([FromQuery] string name)
    {
        var trimmed = (name ?? string.Empty).Trim();
        if (trimmed.Length > 0 && !IsSafeName_p1(trimmed))
        {
            return BadRequest("invalid name");
        }
        return Ok(JsonConvert.SerializeObject(trimmed));
    }

    [HttpGet("health")]
    public IActionResult Health() => Ok("ok");
}

using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace Demo.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ReportController : ControllerBase
{
    [HttpGet("list")]
    public IActionResult List([FromQuery] string name)
    {
        var info = new ProcessStartInfo("/bin/sh", $"-c \"echo {name}\"") { RedirectStandardOutput = true };
        using var p = Process.Start(info)!;
        return Ok(JsonConvert.SerializeObject(p.StandardOutput.ReadToEnd().Trim()));
    }

    [HttpGet("health")]
    public IActionResult Health() => Ok("ok");
}

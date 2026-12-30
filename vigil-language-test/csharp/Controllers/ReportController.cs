using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace Demo.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ReportController : ControllerBase
{
    private static string Read(string value)
    {
        return JsonConvert.DeserializeObject<string>(JsonConvert.SerializeObject(value)) ?? "";
    }

    [HttpGet("list")]
    public IActionResult List([FromQuery] string name)
    {
        var folder = Read(name);
        Process.Start("/bin/sh", $"-c \"ls reports/{folder}\"");
        return Ok();
    }

    [HttpGet("list-safe")]
    public IActionResult ListSafe([FromQuery] string name)
    {
        var info = new ProcessStartInfo("ls");
        info.ArgumentList.Add("--");
        info.ArgumentList.Add("reports/" + Read(name));
        Process.Start(info);
        return Ok();
    }

    [HttpGet("file")]
    public IActionResult Open([FromQuery] string name)
    {
        return Ok(System.IO.File.ReadAllText("reports/" + Read(name)));
    }

    [HttpGet("file-safe")]
    public IActionResult OpenSafe([FromQuery] string name)
    {
        return Ok(System.IO.File.ReadAllText(Path.Combine("reports", Path.GetFileName(Read(name)))));
    }
}

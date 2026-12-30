using Demo.Controllers;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Testing;
using Moq;

namespace Demo.Tests;

public class ReportTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _site;

    public ReportTests(WebApplicationFactory<Program> site) => _site = site;

    [Theory]
    [InlineData("may")]
    [InlineData("june")]
    public void Says_the_name(string name)
    {
        var ok = Assert.IsType<OkObjectResult>(new ReportController().List(name));
        Assert.Equal($"\"{name}\"", ok.Value);
    }

    [Fact]
    public async Task The_site_answers()
    {
        var client = _site.CreateClient();
        Assert.Equal("ok", await client.GetStringAsync("/api/report/health"));
    }

    [Fact]
    public void A_stand_in_works()
    {
        var log = new Mock<IFormatProvider>();
        log.Setup(x => x.GetFormat(typeof(string))).Returns("s");
        Assert.Equal("s", log.Object.GetFormat(typeof(string)));
    }
}

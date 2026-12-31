// Standalone .NET 10 example for #6. No device access or shortcut delivery.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Text.Json.Serialization;

var json = File.ReadAllText(args.Single());
var data = JsonSerializer.Deserialize(json, ReceiverJson.Default.Fixtures);
if (data is not { Version: 1, Cases.Length: > 0 })
    throw new InvalidDataException("Expected receiver cases v1");

foreach (var test in data.Cases)
{
    var downs = new List<int>();
    var ups = new List<int>();
    var pulses = new Queue<int>(test.PracticeMs);
    bool connected = false, held = false;

    foreach (var input in test.Events)
    {
        switch (input.Kind)
        {
            case "connect" when !connected:
            case "disconnect" when connected:
                connected = input.Kind == "connect";
                held = false; // Losing the receiver cannot synthesize a release.
                break;
            case "report" when connected && input.Usages != null:
                bool down = input.Usages.Any(u => u is 0xe9 or 0xea);
                if (down == held) break;
                held = down;
                (down ? downs : ups).Add(input.Ms);
                // Every expected Practice callback needs a distinct delivered
                // release. Swift checks which releases pass the gesture policy.
                if (!down && pulses.TryPeek(out int due) && due == input.Ms + input.DelayMs)
                    pulses.Dequeue();
                break;
            default:
                throw new InvalidDataException($"{test.Id} invalid event at {input.Ms} ms");
        }
    }

    if (!downs.SequenceEqual(test.DownMs) || !ups.SequenceEqual(test.UpMs))
        throw new InvalidDataException(
            $"{test.Id} unexpected edges, down [{string.Join(", ", downs)}] up [{string.Join(", ", ups)}]");
    if (pulses.TryPeek(out int missing))
        throw new InvalidDataException($"{test.Id} no release delivered at {missing} ms");
}
Console.WriteLine($"Checked receiver edges and release times in {data.Cases.Length} cases.");

record Fixtures(int Version, Scenario[] Cases);
record Scenario(string Id, Input[] Events, int[] DownMs, int[] UpMs, int[] PracticeMs);
record Input(int Ms, string Kind, ushort[]? Usages = null, int DelayMs = 0);

[JsonSourceGenerationOptions(PropertyNamingPolicy = JsonKnownNamingPolicy.CamelCase,
    RespectRequiredConstructorParameters = true, RespectNullableAnnotations = true)]
[JsonSerializable(typeof(Fixtures))]
partial class ReceiverJson : JsonSerializerContext;

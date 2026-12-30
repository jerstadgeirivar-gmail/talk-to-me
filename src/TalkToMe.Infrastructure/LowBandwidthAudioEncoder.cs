using System.Runtime.InteropServices;
using NAudio.MediaFoundation;
using NAudio.Wave;
using TalkToMe.Core;

namespace TalkToMe.Infrastructure;

internal static class LowBandwidthAudioEncoder
{
    public const int TargetSampleRate = 16_000;
    public const int TargetBitRate = 24_000;
    private const int MinimumPreferredBitRate = 16_000;
    private const int MaximumPreferredBitRate = 32_000;
    private const int MaximumFallbackBitRate = 64_000;
    private static int _mediaFoundationStarted;

    public static string EncodePcmSlice(
        byte[] pcm16Mono16kHz,
        int offset,
        int length,
        string workingDirectory,
        CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(pcm16Mono16kHz);
        ArgumentException.ThrowIfNullOrWhiteSpace(workingDirectory);
        using RawSourceWaveStream stream = new(
            pcm16Mono16kHz,
            offset,
            length,
            new WaveFormat(TargetSampleRate, 16, 1));
        return Encode(stream, workingDirectory, cancellationToken);
    }

    public static string Encode(
        IWaveProvider source,
        string workingDirectory,
        CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(source);
        ArgumentException.ThrowIfNullOrWhiteSpace(workingDirectory);
        cancellationToken.ThrowIfCancellationRequested();
        EnsureMediaFoundationStarted();

        (MediaType mediaType, string extension, int selectedBitRate) = SelectOutputFormat(source.WaveFormat);
        string outputPath = Path.Combine(workingDirectory, $"{Guid.NewGuid():N}{extension}");
        try
        {
            CancellationAwareWaveProvider cancellationAware = new(source, cancellationToken);
            using (MediaFoundationEncoder encoder = new(mediaType))
            {
                encoder.Encode(outputPath, cancellationAware);
            }

            cancellationToken.ThrowIfCancellationRequested();
            FileInfo encoded = new(outputPath);
            if (!encoded.Exists || encoded.Length == 0)
            {
                throw new TranscriptionException(
                    TranscriptionFailureCategory.RuntimeUnavailable,
                    "Windows Media Foundation produced an empty compressed audio file.");
            }

            RuntimeDiagnostics.Write("audio.encoder.completed", new
            {
                extension,
                bitRate = selectedBitRate,
                outputBytes = encoded.Length,
            });
            return outputPath;
        }
        catch (OperationCanceledException)
        {
            TryDelete(outputPath);
            throw;
        }
        catch (TranscriptionException)
        {
            TryDelete(outputPath);
            throw;
        }
        catch (COMException exception)
        {
            TryDelete(outputPath);
            throw new TranscriptionException(
                TranscriptionFailureCategory.RuntimeUnavailable,
                "Windows Media Foundation failed to compress audio for low-bandwidth upload. Turn off low-bandwidth audio upload in Settings or repair Windows Media features.",
                innerException: exception);
        }
    }

    private static void EnsureMediaFoundationStarted()
    {
        if (Volatile.Read(ref _mediaFoundationStarted) == 1)
        {
            return;
        }

        try
        {
            MediaFoundationApi.Startup();
            Interlocked.Exchange(ref _mediaFoundationStarted, 1);
        }
        catch (COMException exception)
        {
            throw new TranscriptionException(
                TranscriptionFailureCategory.RuntimeUnavailable,
                "Windows Media Foundation is unavailable for low-bandwidth audio compression. Turn off low-bandwidth audio upload in Settings or install the Windows Media Feature Pack.",
                innerException: exception);
        }
    }

    private static (MediaType MediaType, string Extension, int BitRate) SelectOutputFormat(WaveFormat inputFormat)
    {
        (Guid Subtype, string Extension)[] candidates =
        [
            (AudioSubtypes.MFAudioFormat_AAC, ".m4a"),
            (AudioSubtypes.MFAudioFormat_MP3, ".mp3"),
        ];

        foreach ((Guid subtype, string extension) in candidates)
        {
            int? chosenBitRate = TrySelectBitRate(subtype, inputFormat);
            if (chosenBitRate is null)
            {
                continue;
            }

            try
            {
                MediaType? mediaType = MediaFoundationEncoder.SelectMediaType(subtype, inputFormat, chosenBitRate.Value);
                if (mediaType is not null)
                {
                    return (mediaType, extension, chosenBitRate.Value);
                }
            }
            catch (COMException)
            {
            }
        }

        throw new TranscriptionException(
            TranscriptionFailureCategory.RuntimeUnavailable,
            "Windows Media Foundation does not expose a compatible mono AAC or MP3 encoder for 16 kHz speech. Turn off low-bandwidth audio upload in Settings or install the Windows Media Feature Pack.");
    }

    private static int? TrySelectBitRate(Guid subtype, WaveFormat inputFormat)
    {
        int[] available;
        try
        {
            available = MediaFoundationEncoder.GetEncodeBitrates(
                subtype,
                inputFormat.SampleRate,
                inputFormat.Channels);
        }
        catch (COMException)
        {
            return null;
        }

        if (available.Length == 0)
        {
            return null;
        }

        if (available.Contains(TargetBitRate))
        {
            return TargetBitRate;
        }

        int[] preferred = available
            .Where(rate => rate is >= MinimumPreferredBitRate and <= MaximumPreferredBitRate)
            .OrderBy(rate => Math.Abs(rate - TargetBitRate))
            .ThenByDescending(rate => rate)
            .ToArray();
        if (preferred.Length > 0)
        {
            return preferred[0];
        }

        int[] fallback = available
            .Where(rate => rate is > MaximumPreferredBitRate and <= MaximumFallbackBitRate)
            .OrderBy(rate => rate)
            .ToArray();
        return fallback.Length > 0 ? fallback[0] : null;
    }

    private static void TryDelete(string path)
    {
        try
        {
            if (File.Exists(path))
            {
                File.Delete(path);
            }
        }
        catch (IOException)
        {
        }
        catch (UnauthorizedAccessException)
        {
        }
    }

    private sealed class CancellationAwareWaveProvider(
        IWaveProvider inner,
        CancellationToken cancellationToken) : IWaveProvider
    {
        public WaveFormat WaveFormat => inner.WaveFormat;

        public int Read(byte[] buffer, int offset, int count)
        {
            cancellationToken.ThrowIfCancellationRequested();
            return inner.Read(buffer, offset, count);
        }
    }
}

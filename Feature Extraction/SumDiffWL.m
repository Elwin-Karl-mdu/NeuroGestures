function sdWL = SumDiffWL(x)
% Waveform Length på summan och differensen av kanal 1 och kanal 2: [WL(ch1+ch2), WL(ch1-ch2)]
    chSum  = x(:, 1) + x(:, 2);
    chDiff = x(:, 1) - x(:, 2);
    sdWL   = [sum(abs(diff(chSum))), sum(abs(diff(chDiff)))];
end
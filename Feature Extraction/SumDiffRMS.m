function sdRMS = SumDiffRMS(x)
% RMS på summan och differensen av kanal 1 och kanal 2: [RMS(ch1+ch2), RMS(ch1-ch2)]
    chSum  = x(:, 1) + x(:, 2);
    chDiff = x(:, 1) - x(:, 2);
    sdRMS  = [sqrt(mean(chSum.^2)), sqrt(mean(chDiff.^2))];
end
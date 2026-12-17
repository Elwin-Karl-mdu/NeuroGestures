function c = ChannelCorr(x)
% Korrelationskoefficient mellan kanal 1 och kanal 2 inom fönstret
    c1 = x(:, 1);
    c2 = x(:, 2);
    s1 = std(c1);
    s2 = std(c2);
    if s1 == 0 || s2 == 0 || isnan(s1) || isnan(s2)
        c = 0;
    else
        R = corrcoef(c1, c2);
        c = R(1, 2);
        if isnan(c)
            c = 0;
        end
    end
end
function e = LogTotalEnergy(x)
% Beräknar logaritmisk total energi över båda kanalerna
    rmsVal = RMS(x);
    epsVal = 1e-12;
    e = log(sum(rmsVal.^2) + epsVal);
end
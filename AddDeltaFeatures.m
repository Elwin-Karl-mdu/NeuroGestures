function F_out = AddDeltaFeatures(F)
% Lägger till temporal förändring (delta) mot föregående fönster för en enskild inspelning/person.
% Förväntar sig de 19 standardkolumnerna från ExtractFeatures:
%   1-2:   MAV
%   3-4:   RMS
%   5-6:   WL
%   7-8:   ZC
%   9-10:  SSC
%   11:    RatioMAV
%   12:    RatioWL
%   13-14: LogVar
%   15:    LogTotalEnergy
%   16-17: MNF
%   18-19: MDF

    % Kolumner att beräkna delta för: MAV (1,2), WL (5,6), RatioMAV (11), LogTotalEnergy (15)
    deltaCols = [1, 2, 5, 6, 11, 15];

    if size(F, 2) < max(deltaCols)
        error('AddDeltaFeatures förväntar sig minst %d kolumner i F.', max(deltaCols));
    end

    F_sub = F(:, deltaCols);
    deltaF = [zeros(1, numel(deltaCols)); diff(F_sub, 1, 1)];

    F_out = [F, deltaF];
end
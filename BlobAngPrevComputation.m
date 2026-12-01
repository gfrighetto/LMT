
function [BlobAngPrev] = BlobAngPrevComputation(BlobAng, BanglePrev)
% Resolve the 180-deg ambiguity of the ellipse orientation using a
% reference heading (normally the heading in the previous frame).
%
% BlobAng    : ellipse orientation from regionprops (deg, -90 to 90)
% BanglePrev : reference heading (deg, 0-360)
%
% Of the two possible headings, BlobAng and BlobAng+180, return the one
% closest to BanglePrev (circular distance), as a 0-360 deg angle.

Candidates = mod([BlobAng, BlobAng + 180], 360);

if isempty(BanglePrev) || ~isfinite(BanglePrev)
    % No reference available: keep the ellipse orientation as it is
    BlobAngPrev = Candidates(1);
    return
end

CircDist = abs(mod(Candidates - BanglePrev + 180, 360) - 180);
[~, ind] = min(CircDist);
BlobAngPrev = Candidates(ind);

end

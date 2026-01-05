function dacOut = cDAC(vref, switchPosition, capArray)
    
    activeCaps = capArray(1 : length(switchPosition)); % Extract the switching capacitor
    capTotal = sum(capArray); 

    capSelected = sum(activeCaps .* switchPosition);
    dacVout = vref * (capSelected / capTotal);
    dacOut = -dacVout;

end
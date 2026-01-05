function plotSarFft( adc, figureNum, plotMode )
%PLOTSARFFT Plot SAR FFT results from sarAdcFft / sarAdcFft_Pro.
%
% Inputs:
%   adc       : Struct output from sarAdcFft / sarAdcFft_Pro
%   figureNum : Figure number ( default = 1 )
%   plotMode  : 'bin' | 'den' | 'hz'
%              'bin' : adc.psddB ( dBFS/bin ) [ default ]
%              'den' : adc.psdDen_dB ( dBFS/NBWbin )
%              'hz'  : dBFS/Hz ( requires adc.fHz and adc.ENBWHZ )

  %% Default arguments
  if nargin < 2 || isempty( figureNum )
    figureNum = 1;
  end

  if nargin < 3 || isempty( plotMode )
    plotMode = 'bin';
  end

  %% Select spectrum to plot
  switch lower( plotMode )
    case 'bin'
      freqAxis = adc.f;
      psdDb = adc.psddB;
      xLabelStr = 'Normalized Frequency ( f / f_s )';
      yLabelStr = 'Power per bin ( dBFS/bin )';
      xLimRange = [ 0, 0.5 ];

    case 'den'
      freqAxis = adc.f;
      psdDb = adc.psdDen_dB;
      xLabelStr = 'Normalized Frequency ( f / f_s )';
      yLabelStr = 'Density-like ( dBFS/NBW_{bin} )';
      xLimRange = [ 0, 0.5 ];

    case 'hz'
      if ~isfield( adc, 'fHz' ) || isempty( adc.fHz ) || ~isfield( adc, 'ENBWHZ' ) || isempty( adc.ENBWHZ )
        error( 'plotSarFft:MissingHzAxis', ...
          'plotMode = "hz" requires adc.fHz and adc.ENBWHZ ( provide p.fs in analysis ).' );
      end

      freqAxis = adc.fHz;
      % Convert to dBFS/Hz: density-like per NBWbin minus 10log10( ENBWHZ )
      psdDb = adc.psdDen_dB - 10 * log10( adc.ENBWHZ + 1e-30 );
      xLabelStr = 'Frequency ( Hz )';
      yLabelStr = 'Noise density ( dBFS/Hz )';
      xLimRange = [ 0, max( freqAxis ) ];

    otherwise
      error( 'plotSarFft:UnknownMode', 'Unknown plotMode: %s', plotMode );
  end

  %% Create figure and plot
  figure( figureNum );
  clf;

  plot( freqAxis, psdDb, 'b', 'LineWidth', 2.5 );
  hold on;
  grid on;

  xlim( xLimRange );

  % Set ylim ( no top/bottom clipping )
  yMax = max( psdDb );
  yMin = max( -180, min( psdDb ) - 10 );
  ylim( [ yMin, yMax + 10 ] );

  xlabel( xLabelStr, 'FontSize', 12 );
  ylabel( yLabelStr, 'FontSize', 12 );

  title( sprintf( 'FFT Spectrum ( N = %d, Win = %s )', adc.N, adc.window ), ...
    'FontSize', 14, 'FontWeight', 'bold' );

  %% Mark fundamental bin ( center bin only )
  fundIdx = adc.fbin + 1; % 0-based -> 1-based

  if fundIdx >= 1 && fundIdx <= length( adc.psddB )
    if strcmpi( plotMode, 'hz' )
      fundFreq = adc.fbin * ( adc.fs / adc.N );
    else
      fundFreq = adc.fbin / adc.N;
    end

    fundY = interp1( freqAxis, psdDb, fundFreq, 'linear', 'extrap' );
    plot( fundFreq, fundY, 'o', 'MarkerEdgeColor', 'r', 'MarkerSize', 8, 'LineWidth', 2.5 );
  end

  %% Info box
  if fundIdx >= 1 && fundIdx <= length( adc.psddB )
    fundBinDb = adc.psddB( fundIdx );
    fundStr = sprintf( 'Fund( bin ) = %5.2f dBFS/bin', fundBinDb );
  else
    fundStr = 'Fund( bin ) = N/A';
  end

  infoLines = {
    sprintf( 'SNDR = %5.2f dB', adc.sndr )
    sprintf( 'ENOB = %5.2f bits', adc.enob )
    sprintf( 'SFDR = %5.2f dBc', adc.sfdr )
    sprintf( 'THD  = %5.2f dBc', adc.thd )
    sprintf( 'SNR  = %5.2f dB', adc.snr )
    '-----------------'
    fundStr
  };

  boxPos = [ 0.65, 0.65, 0.25, 0.25 ];
  annotation( 'textbox', boxPos, 'String', infoLines, ...
    'FontSize', 11, 'BackgroundColor', 'white', ...
    'EdgeColor', 'black', 'FitBoxToText', 'on' );

  hold off;

end

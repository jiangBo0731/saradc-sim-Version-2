function samples = samplesGenRamp( p )

  if ~isfield( p, 'ts' ) || isempty( p.ts )
    p.ts = 1 / p.fs;
  end

  N = p.fftLen;  
  samples.timeSeries = ( 0 : ( N - 1 ) ).' * p.ts;

  vmin = 0;
  vmax = p.vref;

  tEnd = ( N - 1 ) * p.ts;
  samples.data = vmin + ( vmax - vmin ) * ( samples.timeSeries / tEnd );

end

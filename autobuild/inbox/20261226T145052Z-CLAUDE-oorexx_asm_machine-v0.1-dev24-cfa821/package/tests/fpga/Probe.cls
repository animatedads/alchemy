/* Probe.cls - the programs of programs.txt, made ready for a width of the port.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "AsmMachines.cls"
::options digits 45
::class Probe public
::method all class                         /* array of (chip, base, width, source) */
  here=.context~package~name; here=here~left(here~lastPos("/")); out=.array~new
  s=.stream~new(here"programs.txt"); s~open("read"); lines=s~arrayin; s~close
  text=.nil; heads=.array~new
  do l over lines
    if l~left(1)="#" then iterate
    if l~left(3)="== " then do; text=.array~new; heads~append(.array~of(l~substr(4),text)); iterate; end
    text~append(l)
  end
  do h over heads
    parse value h[1] with chip base widths
    b=x2d(base~substr(3))
    do w over widths~makearray(" ")
      t=h[2]~makestring("L","0A"x)
      do n=9 to 0 by -1
        a=b+n*w%8
        select case chip
          when "m68000", "mos6502" then x="$"d2x(a)
          when "z80", "mcs51" then x="0"d2x(a)"H"
          otherwise x="0x"d2x(a)
        end
        t=t~changestr("@"n,x)
      end
      t=t~changestr("LAST",w%8-1)~changestr("BASE",base)
      if chip="ch32v003" | chip="riscv32" then t=folded(t)
      out~append(.array~of(chip,b,w,t"0A"x))
    end
  end
  return out
::method netlist class
  use arg width
  here=.context~package~name; here=here~left(here~lastPos("/"))
  s=.stream~new(here"probe"width".blif"); s~open("read"); t=s~charin(1,s~chars); s~close
  return t
::method machine class                     /* loaded, with the design in place */
  use arg one,memory="paged"
  m=.AsmMachines~build(one[1],one[4],"",memory)
  space=""; if one[1]="mcs51" then space="XDATA"
  d=m~attach(.AsmMachines~newFpga(self~netlist(one[3])),one[2],space)
  d~setRegister("switches",9)
  return m
::routine folded private                   /* 0x...-0x...+n( to a number, for an assembler without expressions there */
  use arg t
  out=.array~new
  do l over t~makearray("0A"x)
    p=l~pos("0x6")+l~pos("0x4")
    if p>0 & l~pos("(")>p then do
      parse var l before =(p) a "-" b "(" rest
      parse var b b "+" n; if n="" then n=0
      l=before||x2d(a~substr(3))-x2d(b~substr(3))+n"("rest
    end
    out~append(l)
  end
  return out~makestring("L","0A"x)

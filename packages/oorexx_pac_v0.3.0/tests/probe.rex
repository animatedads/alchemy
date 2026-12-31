/* does this interpreter know error 48.7? */
signal on syntax name got
raise syntax 48.7 array("probe", "probe")
got: exit condition("O")~code \== 48.7

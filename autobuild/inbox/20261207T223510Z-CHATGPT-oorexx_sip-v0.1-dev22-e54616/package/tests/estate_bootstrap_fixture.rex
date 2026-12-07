/* Loopback qualification only: the fixture's zone facts are not deployment evidence. */
return sip_zonal_fixture("fixture-sip-password",.true)
::requires "zonal_fixture.cls"

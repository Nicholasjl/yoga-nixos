{ ... }:
{
  networking.hostName = "yoga";
  time.timeZone = "Etc/UTC";
  yoga = {
    user = "yoga";
    uid = 1000;
    # fingerprint.enable = true;
    # lidGuard.enable = true;
    # startupLock.enable = true;
    # hapi.enable = true;
  };
}

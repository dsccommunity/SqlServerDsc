ConvertFrom-StringData @'
    GetCurrentState = Get the current state of the server replication configuration for the instance '{0}'.
    DistributorMode = The distributor mode is currently '{0}' for the instance '{1}'.
    NoDistributorMode = There are currently no distributor mode set for the instance '{0}'.
    NoRemoteDistributor = The parameter RemoteDistributor cannot be empty when DistributorMode is set to 'Remote'.
    ConfigureLocalDistributor = The local distribution will be configured.
    ConfigureRemoteDistributor = The remote distribution will be configured.
    RemoveDistributor = The distribution will be removed.
    TestingConfiguration = Determines if the distribution is configured in desired state.
    CreateDistributionDatabase = Creating the distribution database object '{0}'.
    InstallRemoteDistributor = Installing the remote distributor '{0}'.
    InstallLocalDistributor = Installing the local distributor.
    UninstallDistributor = Uninstalling the distributor.
    CreateDistributorPublisher = Creating the distributor publisher '{0}' on the instance '{1}'.
    FailedInFunction = The call to '{0}' failed.
    ConnectionInfoMismatch = The assembly at '{0}' does not match the replication dependency '{1}'. (SR0001)
    AgentNotObserved = No SQL Agent readiness observation completed.
    AgentStateInvalid = Invalid SQL Agent state returned by instance '{0}'.
    AgentStateObservation = SQL Agent service status={0}; starting flag={1}.
    Agent_Inspection_Pending = SQL Agent service status={0}; Agent XPs={1}; startup flag not inspected.
    AgentReadinessTimeout = Timed out waiting for SQL Agent on instance '{0}' within a {1}-second polling budget. {2}
'@

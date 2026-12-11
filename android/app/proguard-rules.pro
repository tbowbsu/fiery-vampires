# Room creates this database implementation through reflection at startup.
-keep class androidx.work.impl.WorkDatabase_Impl {
    public <init>();
}

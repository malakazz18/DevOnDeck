package com.devondeck.backend.repository;

import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.entity.DeveloperActivity.Kind;
import java.util.List;
import org.springframework.data.jpa.repository.*;

public interface DeveloperActivityRepository extends JpaRepository<DeveloperActivity, Long> {
    List<DeveloperActivity> findByOwnerIdAndKindNotOrderByIdDesc(long ownerId, Kind excluded);
    @Query("select coalesce(sum(a.viewCount), 0) from DeveloperActivity a where a.owner.id = :ownerId and a.kind = :kind")
    long sumViews(long ownerId, Kind kind);

    @Modifying
    @Query(value = """
        insert into developer_activity (owner_id, viewer_id, kind, view_count)
        values (:ownerId, :viewerId, 'PROFILE_VIEW', 1)
        on conflict (owner_id, kind, viewer_id) do update
        set view_count = developer_activity.view_count + 1
        """, nativeQuery = true)
    void recordView(long ownerId, long viewerId);
    List<DeveloperActivity> findByOwnerIdAndKindOrderByIdDesc(long ownerId, Kind kind);
}

package com.devondeck.backend.repository;

import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.entity.DeveloperActivity.Kind;
import java.util.List;
import org.springframework.data.jpa.repository.*;

public interface DeveloperActivityRepository extends JpaRepository<DeveloperActivity, Long> {
    List<DeveloperActivity> findByOwnerIdAndKindNotOrderByIdDesc(long ownerId, Kind excluded);
    long countByOwnerIdAndKind(long ownerId, Kind kind);

    @Modifying
    @Query(value = """
        insert into developer_activity (owner_id, viewer_id, kind)
        values (:ownerId, :viewerId, 'PROFILE_VIEW') on conflict do nothing
        """, nativeQuery = true)
    void recordView(long ownerId, long viewerId);
}
